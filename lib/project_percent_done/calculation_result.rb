module ProjectPercentDone
  class CalculationResult
    attr_reader :percent_done,
                :raw_percent_done,
                :issue_count,
                :not_included_issue_count,
                :estimated_issue_count,
                :unestimated_issue_count,
                :total_weight,
                :included_issue_ids,
                :not_included_issue_ids,
                :included_rows,
                :not_included_rows,
                :warnings,
                :all_project_issue_count,
                :eligible_issue_count,
                :estimated_eligible_issue_count,
                :unestimated_eligible_issue_count,
                :included_issue_count,
                :excluded_invalid_hierarchy_issue_count,
                :excluded_valid_parent_issue_count,
                :excluded_parent_issue_count,
                :excluded_non_progress_issue_count,
                :excluded_non_progress_estimated_hours,
                :excluded_non_progress_applied_weight,
                :non_progress_status_ids,
                :non_progress_tracker_ids,
                :non_progress_status_names,
                :non_progress_tracker_names,
                :ignored_unestimated_issue_count,
                :known_estimated_hours,
                :imputed_weight,
                :estimate_coverage_percent

    def initialize(percent_done:, raw_percent_done:, issue_count:, not_included_issue_count:, estimated_issue_count:, unestimated_issue_count:, total_weight:, included_issue_ids:, not_included_issue_ids:, included_rows: [], not_included_rows: [], warnings: [], all_project_issue_count: 0, eligible_issue_count: 0, estimated_eligible_issue_count: 0, unestimated_eligible_issue_count: 0, included_issue_count: 0, excluded_invalid_hierarchy_issue_count: 0, excluded_valid_parent_issue_count: 0, excluded_parent_issue_count: 0, excluded_non_progress_issue_count: 0, excluded_non_progress_estimated_hours: 0.0, excluded_non_progress_applied_weight: 0.0, non_progress_status_ids: [], non_progress_tracker_ids: [], non_progress_status_names: [], non_progress_tracker_names: [], ignored_unestimated_issue_count: 0, known_estimated_hours: 0.0, imputed_weight: 0.0, estimate_coverage_percent: nil)
      @percent_done = percent_done
      @raw_percent_done = raw_percent_done
      @issue_count = issue_count
      @not_included_issue_count = not_included_issue_count
      @estimated_issue_count = estimated_issue_count
      @unestimated_issue_count = unestimated_issue_count
      @total_weight = total_weight
      @included_issue_ids = included_issue_ids
      @not_included_issue_ids = not_included_issue_ids
      @included_rows = included_rows
      @not_included_rows = not_included_rows
      @warnings = warnings
      @all_project_issue_count = all_project_issue_count
      @eligible_issue_count = eligible_issue_count
      @estimated_eligible_issue_count = estimated_eligible_issue_count
      @unestimated_eligible_issue_count = unestimated_eligible_issue_count
      @included_issue_count = included_issue_count
      @excluded_invalid_hierarchy_issue_count = excluded_invalid_hierarchy_issue_count
      @excluded_valid_parent_issue_count = excluded_valid_parent_issue_count
      @excluded_parent_issue_count = excluded_parent_issue_count
      @excluded_non_progress_issue_count = excluded_non_progress_issue_count
      @excluded_non_progress_estimated_hours = excluded_non_progress_estimated_hours
      @excluded_non_progress_applied_weight = excluded_non_progress_applied_weight
      @non_progress_status_ids = non_progress_status_ids
      @non_progress_tracker_ids = non_progress_tracker_ids
      @non_progress_status_names = non_progress_status_names
      @non_progress_tracker_names = non_progress_tracker_names
      @ignored_unestimated_issue_count = ignored_unestimated_issue_count
      @known_estimated_hours = known_estimated_hours
      @imputed_weight = imputed_weight
      @estimate_coverage_percent = estimate_coverage_percent
    end

    def to_h
      {
        :percent_done => percent_done,
        :raw_percent_done => raw_percent_done,
        :issue_count => issue_count,
        :not_included_issue_count => not_included_issue_count,
        :estimated_issue_count => estimated_issue_count,
        :unestimated_issue_count => unestimated_issue_count,
        :total_weight => total_weight,
        :included_issue_ids => included_issue_ids,
        :not_included_issue_ids => not_included_issue_ids,
        :included_rows => included_rows,
        :not_included_rows => not_included_rows,
        :warnings => warnings,
        :all_project_issue_count => all_project_issue_count,
        :eligible_issue_count => eligible_issue_count,
        :estimated_eligible_issue_count => estimated_eligible_issue_count,
        :unestimated_eligible_issue_count => unestimated_eligible_issue_count,
        :included_issue_count => included_issue_count,
        :excluded_invalid_hierarchy_issue_count => excluded_invalid_hierarchy_issue_count,
        :excluded_valid_parent_issue_count => excluded_valid_parent_issue_count,
        :excluded_parent_issue_count => excluded_parent_issue_count,
        :excluded_non_progress_issue_count => excluded_non_progress_issue_count,
        :excluded_non_progress_estimated_hours => excluded_non_progress_estimated_hours,
        :excluded_non_progress_applied_weight => excluded_non_progress_applied_weight,
        :non_progress_status_ids => non_progress_status_ids,
        :non_progress_tracker_ids => non_progress_tracker_ids,
        :non_progress_status_names => non_progress_status_names,
        :non_progress_tracker_names => non_progress_tracker_names,
        :ignored_unestimated_issue_count => ignored_unestimated_issue_count,
        :known_estimated_hours => known_estimated_hours,
        :imputed_weight => imputed_weight,
        :estimate_coverage_percent => estimate_coverage_percent
      }
    end

    def progress_available?
      total_weight.positive?
    end

    def unavailable_reason
      return nil if progress_available?

      eligible_issue_count.zero? ? :no_eligible_issues : :no_usable_weight
    end
  end
end
