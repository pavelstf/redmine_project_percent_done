require File.expand_path('../../test_helper', __dir__)

class ProjectPercentDoneInvalidHierarchyTest < ActiveSupport::TestCase
  include ProjectPercentDoneTestSupport

  def test_null_cases_have_distinct_reasons_and_reconciled_counters_without_writes
    with_settings(:issue_done_ratio => 'issue_field') do
      parent = create_test_issue(:estimated_hours => 100, :done_ratio => 100)
      create_test_issue(:parent_issue_id => parent.id, :estimated_hours => 2, :done_ratio => 50)
      bad = 3.times.map { create_test_issue(:estimated_hours => 100, :done_ratio => 100) }
      [[nil, nil], [nil, 2], [1, nil]].zip(bad).each do |bounds, issue|
        Issue.where(:id => issue.id).update_all(:lft => bounds[0], :rgt => bounds[1])
      end
      before = Issue.where(:id => bad.map(&:id)).order(:id).pluck(:id, :lft, :rgt)
      with_project_percent_done_settings({}) do
        [:summary, :details].each do |mode|
          result = ProjectPercentDone::ProjectProgressCalculator.new(test_project, :mode => mode).call
          assert_equal 50.0, result.raw_percent_done
          assert_equal 2.0, result.total_weight
          assert_equal 4, result.excluded_parent_issue_count # Stable legacy V1 meaning.
          assert_equal 1, result.excluded_valid_parent_issue_count
          assert_equal 3, result.excluded_invalid_hierarchy_issue_count
          assert_equal result.all_project_issue_count, result.eligible_issue_count +
            result.excluded_valid_parent_issue_count + result.excluded_invalid_hierarchy_issue_count +
            result.excluded_non_progress_issue_count
        end
        plain = ProjectPercentDone::PublicApi::V1.calculate(:project => test_project).to_h
        payload = ProjectPercentDone::PublicApi::V1.calculate(:project => test_project, :include_evidence => true).to_h
        plain.each do |key, value|
          value.nil? ? assert_nil(payload[key]) : assert_equal(value, payload[key])
        end
        bad.each do |issue|
          row = payload[:issue_evidence].find { |item| item[:issue_id] == issue.id }
          assert_equal 'invalid_hierarchy', row[:exclusion_reason]
          assert_equal false, row[:included_in_progress]
          assert_equal false, row[:is_parent]
          assert_equal 0, row[:children_count]
          assert_equal 0.0, row[:applied_weight]
        end
        assert_equal 'parent_issue_excluded', payload[:issue_evidence].find { |row| row[:issue_id] == parent.id }[:exclusion_reason]
        assert_equal 3, payload[:metrics][:excluded_invalid_hierarchy_issue_count]
        assert_equal 1, payload[:metrics][:excluded_valid_parent_issue_count]
        assert_equal '1.0', payload[:provider_metadata][:evidence_schema_version]
        assert_equal '1.2', payload[:provider_metadata][:algorithm_version]
        if defined?(ProjectBudget::ProgressProvider)
          provider = ProjectBudget::ProgressProvider.new
          assert provider.compatible?
          assert_in_delta 50.0, provider.percent(test_project).to_f, 1e-10
        end
      end
      assert_equal before, Issue.where(:id => bad.map(&:id)).order(:id).pluck(:id, :lft, :rgt)
    end
  end

  def test_invalid_reason_precedes_status_tracker_and_unestimated_exclusions
    issue = create_test_issue
    Issue.where(:id => issue.id).update_all(:lft => nil)
    with_project_percent_done_settings('non_progress_status_scope' => 'all',
      'non_progress_status_ids' => [issue.status_id.to_s], 'non_progress_tracker_scope' => 'all',
      'non_progress_tracker_ids' => [issue.tracker_id.to_s], 'unestimated_issue_mode' => 'ignore') do
      payload = ProjectPercentDone::PublicApi::V1.calculate(:project => test_project, :include_evidence => true)
      assert_equal 'invalid_hierarchy', payload.issue_evidence.first[:exclusion_reason]
      assert_equal 1, payload.excluded_invalid_hierarchy_issue_count
      assert_equal 0, payload.excluded_non_progress_issue_count
      assert_equal 0, payload.ignored_unestimated_issue_count
      assert_equal false, payload.progress_available
      assert_nil payload.raw_percent_done
      assert_equal :no_eligible_issues, payload.unavailable_reason
    end
  end

  def test_empty_project_has_zero_diagnostic_counts
    with_project_percent_done_settings({}) do
      result = ProjectPercentDone::PublicApi::V1.calculate(:project => test_project)
      assert_equal 0, result.excluded_invalid_hierarchy_issue_count
      assert_equal 0, result.excluded_valid_parent_issue_count
      assert_equal 0, result.excluded_parent_issue_count
    end
  end

  def test_pph_adapter_preserves_new_metrics_and_evidence_without_capture
    skip 'Optional PPH integration not installed' unless defined?(ProjectProgressHistory::Providers::ProjectPercentDoneAdapter)
    issue = create_test_issue
    Issue.where(:id => issue.id).update_all(:rgt => nil)
    with_project_percent_done_settings({}) do
      assert defined?(ProjectProgressHistory::Providers::ProjectPercentDoneAdapter)
      payload = ProjectProgressHistory::Providers::ProjectPercentDoneAdapter.new.current_progress(:project => test_project)
      assert_equal 1, payload.metrics[:excluded_invalid_hierarchy_issue_count]
      assert_equal 0, payload.metrics[:excluded_valid_parent_issue_count]
      assert_equal 'invalid_hierarchy', payload.issue_evidence.first[:exclusion_reason]
      snapshot_payload = ProjectProgressHistory::SnapshotPayload.build(:progress_result => payload,
        :period_type => 'daily', :snapshot_kind => 'operational',
        :period_start => Date.current, :period_end => Date.current)
      assert_equal 'complete', ProjectProgressHistory::EvidenceStore.new.availability_for(snapshot_payload)
    end
  end

  def test_invalid_parent_keeps_real_child_metadata_and_does_not_rewrite_history
    parent = create_test_issue
    child = create_test_issue(:parent_issue_id => parent.id, :estimated_hours => 2)
    Issue.where(:id => parent.id).update_all(:lft => nil)
    history_counts = lambda do
      counts = [ProjectPercentDoneSnapshot.count]
      if defined?(ProjectProgressHistory::Snapshot) && ProjectProgressHistory::Snapshot.table_available?
        counts += [ProjectProgressHistory::Snapshot.count, ProjectProgressHistory::EvidenceSet.count]
      end
      counts
    end
    before = history_counts.call
    with_project_percent_done_settings({}) do
      payload = ProjectPercentDone::PublicApi::V1.calculate(:project => test_project, :include_evidence => true)
      row = payload.issue_evidence.find { |item| item[:issue_id] == parent.id }
      assert_equal 'invalid_hierarchy', row[:exclusion_reason]
      assert_equal true, row[:is_parent]
      assert_equal 1, row[:children_count]
      assert_equal 0, payload.excluded_valid_parent_issue_count
      assert_equal 1, payload.excluded_invalid_hierarchy_issue_count
      assert_equal 1, payload.excluded_parent_issue_count
      assert_equal [child.id], payload.issue_evidence.select { |item| item[:included_in_progress] }.map { |item| item[:issue_id] }
    end
    assert_equal before, history_counts.call
  end
end
