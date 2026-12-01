require 'set'

module ProjectPercentDone
  class ProjectProgressCalculator
    attr_reader :project, :mode

    def initialize(project, mode: :details)
      @project = project
      @mode = mode.to_sym
    end

    def call
      all_issues = project_issues
      all_issue_ids = all_issues.map(&:id)
      scoped_candidate_issues = calculation_candidates(all_issues)
      excluded_non_progress_issues = scoped_candidate_issues.select { |issue| non_progress_issue?(issue) }
      candidate_issues = scoped_candidate_issues.reject { |issue| non_progress_issue?(issue) }
      candidate_estimated_issues = candidate_issues.select { |issue| estimated?(issue) }
      candidate_unestimated_issues = candidate_issues.reject { |issue| estimated?(issue) }
      aggregate_fields = aggregate_fields_for(
        all_issues,
        scoped_candidate_issues,
        candidate_issues,
        candidate_estimated_issues,
        candidate_unestimated_issues,
        excluded_non_progress_issues
      )

      if candidate_issues.empty?
        warning = all_issues.empty? ? :no_issues : :no_eligible_issues
        diagnostic_average_estimate = average_estimate_for(scoped_candidate_issues.select { |issue| estimated?(issue) })
        aggregate_fields[:excluded_non_progress_applied_weight] =
          excluded_non_progress_issues.sum { |issue| diagnostic_weight_for(issue, diagnostic_average_estimate) }
        not_included_rows = details_mode? ? breakdown_rows_for(all_issues, false, diagnostic_average_estimate) : []

        return empty_result(warning, all_issue_ids, [], all_issue_ids, 0, 0, [], not_included_rows, aggregate_fields)
      end

      average_estimate = average_estimate_for(candidate_estimated_issues)
      included_issues = []

      candidate_issues.each do |issue|
        included_issues << issue if included_weight_for(issue, average_estimate).to_f.positive?
      end

      estimated_issues = included_issues.select { |issue| estimated?(issue) }
      estimated_issue_count = estimated_issues.size
      unestimated_issue_count = included_issues.size - estimated_issue_count
      average_estimate = average_estimate_for(estimated_issues)
      aggregate_fields[:excluded_non_progress_applied_weight] =
        excluded_non_progress_issues.sum { |issue| diagnostic_weight_for(issue, average_estimate) }

      weighted_sum = Rational(0)
      total_weight = Rational(0)
      imputed_weight = Rational(0)

      included_issues.each do |issue|
        weight = weight_for(issue, average_estimate)

        weighted_sum += weighted_value_for(issue, weight)
        total_weight += weight
        imputed_weight += weight unless estimated?(issue)
      end

      aggregate_fields[:included_issue_count] = included_issues.size
      aggregate_fields[:known_estimated_hours] = estimated_issues.sum { |issue| issue.estimated_hours.to_f }
      aggregate_fields[:imputed_weight] = imputed_weight.to_f

      included_issue_ids = included_issues.map(&:id)
      included_id_set = included_issue_ids.to_set
      not_included_issue_ids = all_issue_ids - included_issue_ids
      included_rows = details_mode? ? breakdown_rows_for(included_issues, true, average_estimate) : []
      not_included_rows = details_mode? ? breakdown_rows_for(all_issues.reject { |issue| included_id_set.include?(issue.id) }, false, average_estimate) : []

      if total_weight <= 0
        return empty_result(:no_weight, all_issue_ids, included_issue_ids, not_included_issue_ids, estimated_issue_count, unestimated_issue_count, included_rows, not_included_rows, aggregate_fields)
      end

      # Keep decimal inputs exact through aggregation and rounding. Convert only
      # at the public boundary, preserving the existing Float result contract.
      raw_percent_done = (weighted_sum / total_weight) * 100

      CalculationResult.new(
        :percent_done => rounded(raw_percent_done),
        :raw_percent_done => raw_percent_done.to_f,
        :issue_count => included_issues.size,
        :not_included_issue_count => not_included_issue_ids.size,
        :estimated_issue_count => estimated_issue_count,
        :unestimated_issue_count => unestimated_issue_count,
        :total_weight => total_weight.to_f,
        :included_issue_ids => included_issue_ids,
        :not_included_issue_ids => not_included_issue_ids,
        :included_rows => included_rows,
        :not_included_rows => not_included_rows,
        :warnings => warnings_for(included_issues, unestimated_issue_count),
        **aggregate_fields
      )
    end

    private

    def details_mode?
      mode == :details
    end

    def project_issues
      scope = Issue.where(:project_id => project.id)

      if details_mode?
        scope.includes(:assigned_to, :status, :tracker).to_a
      else
        scope.includes(:status)
             .select(:id, :project_id, :parent_id, :lft, :rgt, :tracker_id, :status_id, :done_ratio, :estimated_hours)
             .to_a
      end
    end

    def calculation_candidates(all_issues)
      return all_issues unless ProjectPercentDone::Settings.issue_scope == 'leaf_issues_only'

      # Redmine's nested set spans projects. A parent is never a leaf, even if
      # all of its children belong to other projects.
      @invalid_hierarchy_issue_ids = all_issues.select { |issue| issue.lft.nil? || issue.rgt.nil? }.map(&:id).to_set
      @parent_issue_ids = all_issues.reject do |issue|
        @invalid_hierarchy_issue_ids.include?(issue.id) || issue.rgt == issue.lft + 1
      end.map(&:id).to_set
      all_issues.reject { |issue| @invalid_hierarchy_issue_ids.include?(issue.id) || @parent_issue_ids.include?(issue.id) }
    end

    def done_ratio_for(issue)
      ratio =
        if ProjectPercentDone::Settings.treat_closed_issues_as_100? && issue_closed?(issue)
          100
        elsif status_done_ratio_enabled?
          status_default_done_ratio(issue) || issue.done_ratio
        else
          issue.done_ratio
        end

      normalize_percent(ratio)
    end

    def status_done_ratio_enabled?
      defined?(Setting) && Setting.issue_done_ratio == 'issue_status'
    end

    def status_default_done_ratio(issue)
      issue.status && issue.status.default_done_ratio
    end

    def issue_closed?(issue)
      if issue.respond_to?(:closed?)
        issue.closed?
      elsif issue.status
        issue.status.is_closed?
      else
        false
      end
    end

    def normalize_percent(value)
      [[value.to_f, 0.0].max, 100.0].min
    end

    def estimated?(issue)
      issue.estimated_hours.to_f > 0
    end

    def average_estimate_for(estimated_issues)
      return nil if estimated_issues.empty?

      estimated_issues.sum(Rational(0)) { |issue| Rational(issue.estimated_hours.to_s) } / estimated_issues.size
    end

    def weight_for(issue, average_estimate)
      return Rational(1) if ProjectPercentDone::Settings.unestimated_issue_mode == 'equal_weight_all'
      return Rational(issue.estimated_hours.to_s) if estimated?(issue)

      case ProjectPercentDone::Settings.unestimated_issue_mode
      when 'use_average_estimate'
        average_estimate || Rational(1)
      when 'use_weight_1'
        Rational(1)
      when 'ignore'
        nil
      else
        average_estimate || Rational(1)
      end
    end

    def included_weight_for(issue, average_estimate)
      weight_for(issue, average_estimate)
    end

    def diagnostic_weight_for(issue, average_estimate)
      weight_for(issue, average_estimate).to_f
    end

    def breakdown_rows_for(issues, included, average_estimate)
      issues.map do |issue|
        applied_weight = included ? weight_for(issue, average_estimate).to_f : 0.0
        effective_done_ratio = done_ratio_for(issue)

        ProjectPercentDone::IssueBreakdownRow.new(
          :issue => issue,
          :included => included,
          :original_done_ratio => normalize_percent(issue.done_ratio),
          :effective_done_ratio => effective_done_ratio,
          :estimated_hours => issue.estimated_hours,
          :applied_weight => applied_weight,
          :weighted_value => included ? weighted_value_for(issue, weight_for(issue, average_estimate)).to_f : 0.0,
          :reason => included ? nil : not_included_reason(issue),
          :notes => notes_for(issue, included, applied_weight, average_estimate)
        )
      end
    end

    def not_included_reason(issue)
      return :invalid_hierarchy if @invalid_hierarchy_issue_ids && @invalid_hierarchy_issue_ids.include?(issue.id)
      return :parent_issue_excluded if ProjectPercentDone::Settings.issue_scope == 'leaf_issues_only' && parent_issue_in_project?(issue)
      return :non_progress_status_and_tracker if excluded_by_non_progress_status?(issue) && excluded_by_non_progress_tracker?(issue)
      return :non_progress_status if excluded_by_non_progress_status?(issue)
      return :non_progress_tracker if excluded_by_non_progress_tracker?(issue)
      return :unestimated_issue_ignored if ProjectPercentDone::Settings.unestimated_issue_mode == 'ignore' && !estimated?(issue)

      :not_in_calculation_scope
    end

    def parent_issue_in_project?(issue)
      @parent_issue_ids && @parent_issue_ids.include?(issue.id)
    end

    def non_progress_issue?(issue)
      excluded_by_non_progress_status?(issue) || excluded_by_non_progress_tracker?(issue)
    end

    def excluded_by_non_progress_status?(issue)
      non_progress_status_ids.include?(issue.status_id.to_i)
    end

    def excluded_by_non_progress_tracker?(issue)
      non_progress_tracker_ids.include?(issue.tracker_id.to_i)
    end

    def non_progress_status_ids
      @non_progress_status_ids ||= ProjectPercentDone::Settings.non_progress_status_ids.to_set
    end

    def non_progress_tracker_ids
      @non_progress_tracker_ids ||= ProjectPercentDone::Settings.non_progress_tracker_ids.to_set
    end

    def notes_for(issue, included, applied_weight, average_estimate)
      notes = []
      notes << :closed_issue_treated_as_100 if included && ProjectPercentDone::Settings.treat_closed_issues_as_100? && issue_closed?(issue)
      notes << :status_done_ratio_used if included && status_done_ratio_enabled? && status_default_done_ratio(issue)
      notes << :average_estimate_used if included && !estimated?(issue) && ProjectPercentDone::Settings.unestimated_issue_mode == 'use_average_estimate' && average_estimate
      notes << :fallback_weight_1_used if included && !estimated?(issue) && applied_weight == 1.0
      notes
    end

    def weighted_value_for(issue, weight)
      (Rational(done_ratio_for(issue).to_s) / 100) * weight
    end

    def rounded(raw_percent_done)
      case ProjectPercentDone::Settings.rounding_mode
      when 'floor'
        raw_percent_done.floor
      when 'ceil'
        raw_percent_done.ceil
      else
        raw_percent_done.round
      end
    end

    def warnings_for(issues, unestimated_issue_count)
      warnings = []
      warnings << :unestimated_issues if unestimated_issue_count.positive?
      warnings << :all_issues_unestimated if unestimated_issue_count == issues.size
      warnings
    end

    def aggregate_fields_for(all_issues, scoped_candidate_issues, eligible_issues, estimated_eligible_issues, unestimated_eligible_issues, excluded_non_progress_issues)
      eligible_count = eligible_issues.size
      {
        :all_project_issue_count => all_issues.size,
        :eligible_issue_count => eligible_count,
        :estimated_eligible_issue_count => estimated_eligible_issues.size,
        :unestimated_eligible_issue_count => unestimated_eligible_issues.size,
        :included_issue_count => 0,
        :excluded_parent_issue_count => all_issues.size - scoped_candidate_issues.size,
        :excluded_invalid_hierarchy_issue_count => @invalid_hierarchy_issue_ids ? @invalid_hierarchy_issue_ids.size : 0,
        :excluded_valid_parent_issue_count => @parent_issue_ids ? @parent_issue_ids.size : 0,
        :excluded_non_progress_issue_count => excluded_non_progress_issues.size,
        :excluded_non_progress_estimated_hours => excluded_non_progress_issues.select { |issue| estimated?(issue) }.sum { |issue| issue.estimated_hours.to_f },
        :excluded_non_progress_applied_weight => excluded_non_progress_issues.select { |issue| estimated?(issue) }.sum { |issue| issue.estimated_hours.to_f },
        :non_progress_status_ids => non_progress_status_ids.to_a,
        :non_progress_tracker_ids => non_progress_tracker_ids.to_a,
        :non_progress_status_names => ProjectPercentDone::Settings.non_progress_statuses.map(&:name),
        :non_progress_tracker_names => ProjectPercentDone::Settings.non_progress_trackers.map(&:name),
        :ignored_unestimated_issue_count => ProjectPercentDone::Settings.unestimated_issue_mode == 'ignore' ? unestimated_eligible_issues.size : 0,
        :known_estimated_hours => 0.0,
        :imputed_weight => 0.0,
        :estimate_coverage_percent => eligible_count.positive? ? (estimated_eligible_issues.size.to_f / eligible_count) * 100.0 : nil
      }
    end

    def empty_result(warning, all_issue_ids = [], included_issue_ids = [], not_included_issue_ids = all_issue_ids, estimated_issue_count = 0, unestimated_issue_count = 0, included_rows = [], not_included_rows = [], aggregate_fields = {})
      CalculationResult.new(
        :percent_done => 0,
        :raw_percent_done => 0.0,
        :issue_count => included_issue_ids.size,
        :not_included_issue_count => not_included_issue_ids.size,
        :estimated_issue_count => estimated_issue_count,
        :unestimated_issue_count => unestimated_issue_count,
        :total_weight => 0.0,
        :included_issue_ids => included_issue_ids,
        :not_included_issue_ids => not_included_issue_ids,
        :included_rows => included_rows,
        :not_included_rows => not_included_rows,
        :warnings => [warning],
        **aggregate_fields
      )
    end
  end
end
