require File.expand_path('../test_helper', __dir__)
require 'csv'

class ProjectPercentDoneControllerTest < ActionController::TestCase
  include ProjectPercentDoneTestSupport

  def setup
    @request.session[:user_id] = 1
    Setting.issue_done_ratio = 'issue_field'
  end

  def test_json_endpoint_returns_not_found_when_rest_api_is_disabled
    with_project_percent_done_settings('enable_rest_api' => '0') do
      get :show, :params => { :project_id => test_project.identifier, :format => 'json' }

      assert_response 404
    end
  end

  def test_json_endpoint_returns_project_percent_done_when_rest_api_is_enabled
    create_test_issue(:done_ratio => 50, :estimated_hours => 10)

    with_project_percent_done_settings('enable_rest_api' => '1') do
      get :show, :params => { :project_id => test_project.identifier, :format => 'json' }

      assert_response :success
      payload = ActiveSupport::JSON.decode(@response.body)
      assert_equal 50, payload['project_percent_done']['percent_done']
      assert_equal test_project.identifier, payload['project_percent_done']['project_identifier']
      assert_equal(
        %w[
          calculation_mode closed_issue_mode estimated_issue_count
          excluded_non_progress_applied_weight
          excluded_non_progress_estimated_hours excluded_non_progress_issue_count
          issue_count non_progress_status_ids non_progress_status_names
          non_progress_status_scope non_progress_tracker_ids
          non_progress_tracker_names non_progress_tracker_scope
          not_included_issue_count percent_done
          project_id project_identifier raw_percent_done total_weight progress_available unavailable_reason
          unestimated_issue_count unestimated_issue_mode warnings
        ].sort,
        payload['project_percent_done'].keys.sort
      )
    end
  end

  def test_regular_user_can_view_aggregate_history_without_issue_snapshot_subjects
    snapshot = ProjectPercentDoneSnapshot.create!(
      :project => test_project, :snapshot_kind => 'official', :period_end => Date.new(2026, 7, 12),
      :captured_at => Time.zone.local(2026, 7, 12, 23, 59), :project_state => 'active',
      :display_percent_done => 50
    )
    ProjectPercentDoneIssueSnapshot.create!(
      :snapshot => snapshot, :issue_id => 999_999, :subject => 'ADMIN-ONLY HISTORIC SUBJECT', :included => true
    )
    user = User.where(:admin => false).where.not(:status => User::STATUS_ANONYMOUS).first
    @request.session[:user_id] = user.id

    with_project_percent_done_settings(
      'display_project_tab' => '1',
      'history_enabled' => '1',
      'history_visibility' => 'project_access'
    ) do
      get :history, :params => { :project_id => test_project.identifier }
      assert_response :success
      assert_includes @response.body, I18n.t(:label_project_percent_done_history)
      refute_includes @response.body, 'ADMIN-ONLY HISTORIC SUBJECT'
    end
  end

  def test_calculation_and_history_are_rendered_on_separate_pages
    with_project_percent_done_settings(
      'display_project_tab' => '1',
      'history_enabled' => '1',
      'history_visibility' => 'project_access'
    ) do
      get :show, :params => { :project_id => test_project.identifier }

      assert_response :success
      assert_equal :project_percent_done, @controller.current_menu_item
      assert_includes @response.body, I18n.t(:label_project_percent_done_details)
      assert_select "a[href=\"#{project_percent_done_history_path(:project_id => test_project.identifier)}\"]",
                    :text => I18n.t(:label_project_percent_done_history_tab)
      refute_includes @response.body, 'data-ppd-history'

      get :history, :params => { :project_id => test_project.identifier }

      assert_response :success
      assert_equal :project_percent_done_history, @controller.current_menu_item
      assert_select 'section[data-ppd-history]', :count => 1
      assert_select "form.ppd-history-controls[action=\"#{project_percent_done_history_path(:project_id => test_project.identifier)}\"]"
      assert_select 'select[name=?]', 'history_period_type'
      assert_includes @response.body, I18n.t(
        :text_project_percent_done_history_no_official_snapshots,
        :period_type => I18n.t(:label_project_percent_done_history_period_type_weekly).downcase
      )
      assert_includes @response.body, I18n.t(:label_project_percent_done_history_chart_mode_control)
      refute_includes @response.body, I18n.t(:label_project_percent_done_history_chart_mode)
    end
  end

  def test_calculation_details_render_issue_table_filters
    parent = create_test_issue(:subject => 'Parent task', :done_ratio => 100, :estimated_hours => 20)
    create_test_issue(:subject => 'Included child task', :parent_issue_id => parent.id, :done_ratio => 50, :estimated_hours => 10)

    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => { :project_id => test_project.identifier }

      assert_response :success
      assert_select 'div.box.ppd-issue-list-section.ppd-collapsible-section', :count => 2
      assert_select 'div.ppd-issue-list-section[data-ppd-section="included"]' do
        assert_select 'a.icon.icon-save[href*=".csv"][href*="table=included"][data-ppd-csv-link][data-ppd-csv-base]',
                      :text => 'CSV'
        assert_select 'a.icon.icon-save[title=?]', I18n.t(:tooltip_project_percent_done_csv_included)
        assert_select 'button.ppd-section-toggle[data-ppd-toggle-section="included"][aria-expanded="false"]',
                      :text => /#{Regexp.escape(I18n.t(:label_project_percent_done_included_issues))}/
        assert_select 'div.ppd-collapsible-body[data-ppd-section-body="included"][hidden]'
      end
      assert_select 'div.ppd-issue-list-section[data-ppd-section="not-included"]' do
        assert_select 'a.icon.icon-save[href*=".csv"][href*="table=not_included"][data-ppd-csv-link][data-ppd-csv-base]',
                      :text => 'CSV'
        assert_select 'a.icon.icon-save[title=?]', I18n.t(:tooltip_project_percent_done_csv_not_included)
        assert_select 'button.ppd-section-toggle[data-ppd-toggle-section="not-included"][aria-expanded="false"]',
                      :text => /#{Regexp.escape(I18n.t(:label_project_percent_done_not_included_issues))}/
        assert_select 'div.ppd-collapsible-body[data-ppd-section-body="not-included"][hidden]'
      end
      assert_select 'div.ppd-table-filter[data-ppd-filter-controls="ppd-included-issues"]' do
        assert_select 'label span', :text => I18n.t(:label_project_percent_done_filter)
        assert_select 'input[type="search"][data-ppd-filter-search]'
        assert_select 'select[data-ppd-filter-status]'
        assert_select 'select[data-ppd-filter-secondary]'
        assert_select 'button.ppd-filter-chip.ppd-filter-chip-all[data-ppd-quick-filter=""] span.ppd-filter-count-badge',
                      :text => '1'
        assert_select 'button[data-ppd-quick-filter="closed_as_100"] span.ppd-filter-count-badge'
        assert_select 'span[data-ppd-filter-count]'
      end
      assert_select 'table#ppd-included-issues[data-ppd-filter-table]' do
        assert_select 'th.ppd-issue-subject', :text => I18n.t(:field_subject)
        assert_select 'td.ppd-issue-subject'
        assert_select 'tr[data-ppd-filter-row][data-ppd-search][data-ppd-status][data-ppd-secondary][data-ppd-quick]'
        assert_select 'tr[data-ppd-filter-empty][hidden]'
      end
      assert_select 'div.ppd-table-filter[data-ppd-filter-controls="ppd-not-included-issues"]' do
        assert_select 'label span', :text => I18n.t(:label_project_percent_done_filter)
        assert_select 'button.ppd-filter-chip.ppd-filter-chip-all[data-ppd-quick-filter=""] span.ppd-filter-count-badge'
        assert_select 'button[data-ppd-quick-filter="parent_issue_excluded"] span.ppd-filter-count-badge'
        assert_select 'button[data-ppd-quick-filter="non_progress_status"] span.ppd-filter-count-badge'
        assert_select 'span[data-ppd-filter-count]'
      end
      assert_select 'table#ppd-not-included-issues[data-ppd-filter-table]' do
        assert_select 'th.ppd-issue-subject', :text => I18n.t(:field_subject)
        assert_select 'td.ppd-issue-subject'
        assert_select 'tr[data-ppd-filter-row][data-ppd-quick="parent_issue_excluded"]'
      end
      assert_includes @response.body, 'refreshFilter'
      assert_includes @response.body, 'updateCsvLink'
      assert_includes @response.body, 'setSectionExpanded'
      assert_includes @response.body, I18n.t(:text_project_percent_done_filter_placeholder)
      assert_select 'p.project-percent-done-visibility-summary',
                    :text => I18n.t(
                      :text_project_percent_done_issue_visibility_summary,
                      :visible_included => 1,
                      :total_included => 1,
                      :visible_not_included => 1,
                      :total_not_included => 1
                    )
    end
  end

  def test_calculation_details_show_visible_detail_coverage_without_changing_project_truth
    public_parent = create_test_issue(:subject => 'Public parent detail', :done_ratio => 0, :estimated_hours => 20)
    create_test_issue(
      :subject => 'Public visible detail',
      :parent_issue_id => public_parent.id,
      :done_ratio => 0,
      :estimated_hours => 10
    )
    private_parent = create_test_issue(
      :subject => 'Private parent detail',
      :done_ratio => 100,
      :estimated_hours => 20,
      :is_private => true
    )
    create_test_issue(
      :subject => 'Private hidden detail',
      :parent_issue_id => private_parent.id,
      :done_ratio => 100,
      :estimated_hours => 10,
      :is_private => true
    )
    user = User.where(:admin => false).where.not(:status => User::STATUS_ANONYMOUS).first
    @request.session[:user_id] = user.id

    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => { :project_id => test_project.identifier }

      assert_response :success
      assert_select 'p.project-percent-done-visibility-summary',
                    :text => I18n.t(
                      :text_project_percent_done_issue_visibility_summary,
                      :visible_included => 1,
                      :total_included => 2,
                      :visible_not_included => 1,
                      :total_not_included => 2
                    )
      assert_select 'p.warning', :text => I18n.t(:text_project_percent_done_hidden_included_issues, :count => 1)
      assert_select 'p.warning', :text => I18n.t(:text_project_percent_done_hidden_not_included_issues, :count => 1)
      assert_includes @response.body, '50%'
      assert_includes @response.body, 'Public visible detail'
      assert_includes @response.body, 'Public parent detail'
      refute_includes @response.body, 'Private hidden detail'
      refute_includes @response.body, 'Private parent detail'

      get :show, :params => { :project_id => test_project.identifier, :format => 'csv', :table => 'included' }

      assert_response :success
      rows = CSV.parse(@response.body.delete_prefix("\uFEFF"))
      subjects = rows.drop(1).map { |row| row.fetch(1) }
      assert_equal ['Public visible detail'], subjects
      refute_includes rows.flatten, 'Private hidden detail'
    end
  end

  def test_calculation_details_csv_exports_visible_included_issue_rows
    create_test_issue(:subject => 'Included CSV task', :done_ratio => 50, :estimated_hours => 10)

    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => { :project_id => test_project.identifier, :format => 'csv', :table => 'included' }

      assert_response :success
      assert_equal 'text/csv', @response.media_type
      assert_includes @response.headers['Content-Disposition'], 'project-percent-done'
      assert_includes @response.body, I18n.t(:field_subject)
      assert_includes @response.body, 'Included CSV task'
      assert_includes @response.body, '50.00%'
    end
  end

  def test_calculation_details_csv_filters_included_rows_and_names_file_with_filters
    create_test_issue(:subject => 'Estimated CSV task', :done_ratio => 50, :estimated_hours => 10)
    create_test_issue(:subject => 'Unestimated needle CSV task', :done_ratio => 20, :estimated_hours => nil)
    create_test_issue(:subject => 'Unestimated other CSV task', :done_ratio => 30, :estimated_hours => nil)

    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => {
        :project_id => test_project.identifier,
        :format => 'csv',
        :table => 'included',
        :filter_quick => 'unestimated',
        :filter_search => 'needle'
      }

      assert_response :success
      assert_match(
        /project-percent-done-#{Regexp.escape(test_project.identifier)}-included-unestimated-search-needle-\d{4}-\d{2}-\d{2}\.csv/,
        @response.headers['Content-Disposition']
      )
      rows = CSV.parse(@response.body.delete_prefix("\uFEFF"))
      subjects = rows.drop(1).map { |row| row.fetch(1) }
      assert_equal ['Unestimated needle CSV task'], subjects
    end
  end

  def test_calculation_details_csv_escapes_formula_like_included_subjects
    [
      '=HYPERLINK("http://example.test")',
      "\t=TAB_PREFIXED_FORMULA()"
    ].each do |subject|
      create_test_issue(:subject => subject, :done_ratio => 50, :estimated_hours => 10)
    end

    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => { :project_id => test_project.identifier, :format => 'csv', :table => 'included' }

      assert_response :success
      rows = CSV.parse(@response.body.delete_prefix("\uFEFF"))
      assert_includes rows.flatten, "'=HYPERLINK(\"http://example.test\")"
      assert_includes rows.flatten, "'\t=TAB_PREFIXED_FORMULA()"
      refute_includes rows.flatten, '=HYPERLINK("http://example.test")'
      refute_includes rows.flatten, "\t=TAB_PREFIXED_FORMULA()"
    end
  end

  def test_calculation_details_csv_exports_visible_not_included_issue_rows
    parent = create_test_issue(:subject => 'Parent CSV task', :done_ratio => 100, :estimated_hours => 20)
    create_test_issue(:subject => 'Child CSV task', :parent_issue_id => parent.id, :done_ratio => 50, :estimated_hours => 10)

    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => { :project_id => test_project.identifier, :format => 'csv', :table => 'not_included' }

      assert_response :success
      assert_equal 'text/csv', @response.media_type
      assert_includes @response.body, I18n.t(:label_project_percent_done_reason)
      assert_includes @response.body, 'Parent CSV task'
      assert_includes @response.body, I18n.t(:label_project_percent_done_reason_parent_issue_excluded)
    end
  end

  def test_calculation_details_csv_filters_not_included_rows_and_names_file_with_filters
    parent = create_test_issue(:subject => 'Parent filtered CSV task', :done_ratio => 100, :estimated_hours => 20)
    create_test_issue(:subject => 'Child CSV task', :parent_issue_id => parent.id, :done_ratio => 50, :estimated_hours => 10)
    create_test_issue(:subject => 'Other included CSV task', :done_ratio => 30, :estimated_hours => 4)

    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => {
        :project_id => test_project.identifier,
        :format => 'csv',
        :table => 'not_included',
        :filter_quick => 'parent_issue_excluded',
        :filter_secondary => 'parent_issue_excluded'
      }

      assert_response :success
      assert_match(
        /project-percent-done-#{Regexp.escape(test_project.identifier)}-not_included-parent-issue-excluded-filter-parent-issue-excluded-\d{4}-\d{2}-\d{2}\.csv/,
        @response.headers['Content-Disposition']
      )
      rows = CSV.parse(@response.body.delete_prefix("\uFEFF"))
      subjects = rows.drop(1).map { |row| row.fetch(1) }
      assert_equal ['Parent filtered CSV task'], subjects
    end
  end

  def test_calculation_details_csv_escapes_formula_like_not_included_subjects
    parent = create_test_issue(:subject => '@SUM(1,2)', :done_ratio => 100, :estimated_hours => 20)
    cr_parent = create_test_issue(:subject => "\r=CR_PREFIXED_FORMULA()", :done_ratio => 100, :estimated_hours => 20)
    create_test_issue(:subject => 'Child CSV task', :parent_issue_id => parent.id, :done_ratio => 50, :estimated_hours => 10)
    create_test_issue(:subject => 'Child CR CSV task', :parent_issue_id => cr_parent.id, :done_ratio => 50, :estimated_hours => 10)

    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => { :project_id => test_project.identifier, :format => 'csv', :table => 'not_included' }

      assert_response :success
      rows = CSV.parse(@response.body.delete_prefix("\uFEFF"))
      assert_includes rows.flatten, "'@SUM(1,2)"
      assert_includes rows.flatten, "'\r=CR_PREFIXED_FORMULA()"
      refute_includes rows.flatten, '@SUM(1,2)'
      refute_includes rows.flatten, "\r=CR_PREFIXED_FORMULA()"
    end
  end

  def test_history_page_can_render_monthly_snapshots
    ProjectPercentDoneSnapshot.create!(
      :project => test_project, :snapshot_kind => 'official', :period_type => 'monthly',
      :period_end => Date.new(2026, 7, 31),
      :captured_at => Time.zone.local(2026, 8, 1, 0, 15), :project_state => 'active',
      :display_percent_done => 44
    )

    with_project_percent_done_settings(
      'display_project_tab' => '1',
      'history_enabled' => '1',
      'history_visibility' => 'project_access'
    ) do
      get :history, :params => {
        :project_id => test_project.identifier,
        :history_period_type => 'monthly',
        :history_period => '6'
      }

      assert_response :success
      assert_select 'select[name=?] option[selected=?][value=?]', 'history_period_type', 'selected', 'monthly'
      assert_includes @response.body, '44%'
      refute_includes @response.body, I18n.t(:label_project_percent_done_history_forecast)
    end
  end

  def test_project_menu_items_use_project_visibility_permission
    items = Redmine::MenuManager.items(:project_menu)
    calculation_item = items.children.detect { |item| item.name == :project_percent_done }
    history_item = items.children.detect { |item| item.name == :project_percent_done_history }
    user = User.where(:admin => false).where.not(:status => User::STATUS_ANONYMOUS).first

    assert_equal :view_project, calculation_item.permission
    assert_equal :view_project, history_item.permission

    with_project_percent_done_settings(
      'display_project_tab' => '1',
      'history_enabled' => '1',
      'history_visibility' => 'project_access'
    ) do
      assert_nothing_raised { calculation_item.allowed?(user, test_project) }
      assert_nothing_raised { history_item.allowed?(user, test_project) }
    end
  end

  def test_history_page_is_not_available_without_enabled_collection_or_existing_history
    with_project_percent_done_settings('history_enabled' => '0', 'history_visibility' => 'project_access') do
      get :history, :params => { :project_id => test_project.identifier }

      assert_response 404
    end
  end

  def test_history_page_is_hidden_when_collection_runs_in_shadow_mode
    with_project_percent_done_settings('history_enabled' => '1', 'history_visibility' => 'hidden') do
      get :history, :params => { :project_id => test_project.identifier }

      assert_response 404
    end
  end

  def test_admin_only_history_visibility_allows_admin_but_not_regular_user
    with_project_percent_done_settings('history_enabled' => '1', 'history_visibility' => 'admins_only') do
      get :history, :params => { :project_id => test_project.identifier }
      assert_response :success

      user = User.where(:admin => false).where.not(:status => User::STATUS_ANONYMOUS).first
      @request.session[:user_id] = user.id

      get :history, :params => { :project_id => test_project.identifier }
      assert_response 404
    end
  end
end
