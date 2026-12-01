require File.expand_path('../../test_helper', __dir__)

class ProjectPercentDone::History::SnapshotCollectorTest < ActiveSupport::TestCase
  include ProjectPercentDoneTestSupport

  def setup
    Setting.issue_done_ratio = 'issue_field'
    @custom_field = create_project_type_custom_field
    set_project_custom_field_values(test_project, @custom_field, ['Internal'])
    create_test_issue(:done_ratio => 50, :estimated_hours => 10)
  end

  def test_monday_capture_creates_direct_official_snapshot_with_issue_details
    with_history_settings do
      result = collect_at(2026, 7, 13, 0, 15)
      snapshot = ProjectPercentDoneSnapshot.official.find_by!(
        :project_id => test_project.id,
        :period_type => 'weekly',
        :period_end => Date.new(2026, 7, 12)
      )

      assert_equal 'successful', result.run.status
      assert_equal 'direct', snapshot.snapshot_source
      assert_equal 'on_time', snapshot.timing
      assert_equal 50, snapshot.display_percent_done
      assert_equal 1, snapshot.issue_snapshots.count
      assert_equal 1, result.run.snapshots_promoted
      assert_equal 1, result.run.issue_snapshots_created
    end
  end

  def test_duration_uses_monotonic_clock_independent_of_historical_now
    logical_now = Time.zone.local(2020, 1, 6, 0, 20)
    ticks = [100.0, 101.25].each
    with_progress_history_plugin_active(false) do
      with_history_settings do
        result = ProjectPercentDone::History::SnapshotCollector.new(:now => logical_now,
          :source => 'test', :clock => -> { ticks.next }).call
        assert_equal 1250, result.run.duration_ms
        assert_equal logical_now, result.run.started_at
        assert_operator result.run.completed_at, :>, logical_now
      end
    end
  end

  def test_daily_capture_rotates_only_the_previous_operational_snapshot
    with_history_settings do
      collect_at(2026, 7, 13, 0, 15)
      collect_at(2026, 7, 14, 0, 15)
      first_operational = ProjectPercentDoneSnapshot.operational.find_by!(:project_id => test_project.id)

      collect_at(2026, 7, 15, 0, 15)

      assert_equal 1, ProjectPercentDoneSnapshot.weekly_official.where(:project_id => test_project.id).count
      assert_equal 1, ProjectPercentDoneSnapshot.operational.where(:project_id => test_project.id).count
      refute ProjectPercentDoneSnapshot.exists?(first_operational.id)
    end
  end

  def test_missed_monday_promotes_the_closer_snapshot_before_sunday_end
    with_history_settings do
      collect_at(2026, 7, 12, 0, 15)
      previous = ProjectPercentDoneSnapshot.operational.find_by!(:project_id => test_project.id)

      collect_at(2026, 7, 14, 0, 15)
      official = ProjectPercentDoneSnapshot.official.find_by!(
        :project_id => test_project.id,
        :period_type => 'weekly',
        :period_end => Date.new(2026, 7, 12)
      )

      assert_equal previous.id, official.id
      assert_equal 'promoted', official.snapshot_source
      assert_equal 'early', official.timing
      assert_operator official.deviation_seconds, :>, 0
      assert_equal 1, ProjectPercentDoneSnapshot.operational.where(:project_id => test_project.id).count
    end
  end

  def test_repeated_execution_keeps_only_one_operational_snapshot_per_day
    with_history_settings do
      collect_at(2026, 7, 14, 0, 15)
      collect_at(2026, 7, 14, 8, 0)
      third = collect_at(2026, 7, 14, 12, 0)

      assert_equal 'successful', third.run.status
      assert_equal 0, third.run.projects_failed
      assert_equal 1, ProjectPercentDoneSnapshot.operational.where(:project_id => test_project.id).count
      assert_equal 0, third.run.snapshots_created
      assert_equal 0, third.run.snapshots_promoted
      assert_equal 0, third.run.issue_snapshots_created
    end
  end

  def test_candidate_outside_configured_tolerance_is_not_promoted
    with_history_settings('history_promotion_tolerance_days' => '0') do
      collect_at(2026, 7, 14, 0, 15)

      assert_equal 0, ProjectPercentDoneSnapshot.weekly_official.where(:project_id => test_project.id).count
      assert_equal 1, ProjectPercentDoneSnapshot.operational.where(:project_id => test_project.id).count
    end
  end

  def test_first_day_of_month_creates_due_monthly_official_snapshot
    with_history_settings do
      result = collect_at(2026, 8, 1, 0, 15)
      snapshot = ProjectPercentDoneSnapshot.monthly_official.find_by!(
        :project_id => test_project.id,
        :period_end => Date.new(2026, 7, 31)
      )

      assert_equal 'successful', result.run.status
      assert_equal 'monthly', snapshot.period_type
      assert_equal 'direct', snapshot.snapshot_source
      assert_equal 1, result.run.snapshots_promoted
    end
  end

  def test_snapshot_uses_and_stores_non_progress_exclusions
    dropped = IssueStatus.create!(:name => "Dropped #{SecureRandom.hex(3)}", :is_closed => true)
    dropped_issue = create_test_issue(:status => dropped, :done_ratio => 100, :estimated_hours => 30)

    with_history_settings(
      'non_progress_status_scope' => 'closed_only',
      'non_progress_status_ids' => [dropped.id.to_s]
    ) do
      collect_at(2026, 7, 14, 0, 15)
      snapshot = latest_project_snapshot
      settings = snapshot.calculation_settings

      assert_equal 50, snapshot.display_percent_done
      assert_equal [dropped.id], settings['non_progress_status_ids']
      assert_equal 'none', settings['non_progress_tracker_scope']
      assert_equal [], settings['non_progress_tracker_ids']
      assert_equal [
        { 'id' => dropped.id, 'name' => dropped.name, 'is_closed' => true }
      ], settings['non_progress_statuses']
      assert_equal 2, snapshot.issue_snapshots.count
      assert_equal 'non_progress_status', snapshot.issue_snapshots.find_by!(:issue_id => dropped_issue.id).exclusion_reason
    end
  end

  def test_existing_snapshot_keeps_original_exclusion_settings_after_settings_change
    dropped = IssueStatus.create!(:name => "Dropped #{SecureRandom.hex(3)}", :is_closed => true)

    with_history_settings(
      'non_progress_status_scope' => 'closed_only',
      'non_progress_status_ids' => [dropped.id.to_s]
    ) do
      collect_at(2026, 7, 14, 0, 15)
    end

    snapshot = latest_project_snapshot
    with_history_settings('non_progress_status_ids' => []) do
      assert_equal [dropped.id], snapshot.reload.calculation_settings['non_progress_status_ids']
    end
  end

  def test_weekly_and_monthly_official_snapshots_can_share_period_end
    with_history_settings do
      result = collect_at(2026, 6, 1, 0, 15)

      weekly = ProjectPercentDoneSnapshot.weekly_official.find_by!(
        :project_id => test_project.id,
        :period_end => Date.new(2026, 5, 31)
      )
      monthly = ProjectPercentDoneSnapshot.monthly_official.find_by!(
        :project_id => test_project.id,
        :period_end => Date.new(2026, 5, 31)
      )

      refute_equal weekly.id, monthly.id
      assert_equal weekly.captured_at, monthly.captured_at
      assert_equal 1, weekly.issue_snapshots.count
      assert_equal 1, monthly.issue_snapshots.count
      assert_equal 2, result.run.snapshots_promoted
      assert_equal 2, result.run.issue_snapshots_created
    end
  end

  def test_initial_collection_skips_untracked_closed_project
    test_project.update!(:status => Project::STATUS_CLOSED)

    with_history_settings do
      result = collect_at(2026, 7, 13, 0, 15)

      assert_equal 0, result.run.projects_processed
      assert_equal 0, result.run.snapshots_created
      assert_not ProjectPercentDoneSnapshot.where(:project_id => test_project.id).exists?
    end
  end

  def test_progress_history_owner_disables_collection_without_old_history_writes
    with_history_settings do
      with_progress_history_plugin_active(true) do
        result = nil

        assert_no_difference -> { ProjectPercentDoneCollectionRun.count } do
          assert_no_difference -> { ProjectPercentDoneSnapshot.count } do
            assert_no_difference -> { ProjectPercentDoneIssueSnapshot.count } do
              result = collect_at(2026, 7, 13, 0, 15)
            end
          end
        end

        assert_equal 'disabled', result.run.status
        assert_equal 0, result.run.projects_processed
        assert_equal ['redmine_project_progress_history'], result.run.errors_list
      end
    end
  end

  private

  def with_history_settings(extra = {}, &block)
    with_project_percent_done_settings(
      {
        'history_enabled' => '1',
        'history_detail_level' => 'project_and_issues',
        'history_project_type_custom_field_id' => @custom_field.id.to_s,
        'history_project_type_values' => ['Internal']
      }.merge(extra),
      &block
    )
  end

  def collect_at(year, month, day, hour, minute)
    now = Time.zone.local(year, month, day, hour, minute)
    travel_to(now) do
      ProjectPercentDone::History::SnapshotCollector.new(:now => now, :source => 'test').call
    end
  end

  def latest_project_snapshot
    ProjectPercentDoneSnapshot.where(:project_id => test_project.id).latest_first.first!
  end
end
