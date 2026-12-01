require File.expand_path('../test_helper', __dir__)

class ProjectPercentDoneUnavailableTest < ActionController::TestCase
  tests ProjectPercentDoneController
  include ProjectPercentDoneTestSupport

  def setup
    @request.session[:user_id] = 1
  end

  def test_empty_and_ignored_projects_have_null_rest_progress_and_no_bar
    with_project_percent_done_settings('display_project_tab' => '1', 'enable_rest_api' => '1', 'unestimated_issue_mode' => 'ignore') do
      [[:no_eligible_issues, false], [:no_usable_weight, true]].each do |reason, create|
        create_test_issue if create
        get :show, :params => { :project_id => test_project.identifier }
        assert_response :success
        assert_select "p.warning[data-ppd-unavailable='#{reason}']"
        assert_select 'table.progress', :count => 0
        get :show, :params => { :project_id => test_project.identifier, :format => 'json' }
        assert_response :success
        payload = JSON.parse(@response.body).fetch('project_percent_done')
        assert_equal false, payload['progress_available']
        assert_equal reason.to_s, payload['unavailable_reason']
        assert_nil payload['percent_done']
        assert_nil payload['raw_percent_done']
        get :show, :params => { :project_id => test_project.identifier, :format => 'xml' }
        assert_response :success
        assert_select 'progress_available', :text => 'false'
        assert_select 'unavailable_reason', :text => reason.to_s
        assert_select 'percent_done[nil="true"]'
      end
    end
  end

  def test_real_zero_remains_available_in_html_and_rest
    with_settings(:issue_done_ratio => 'issue_field') do
      create_test_issue(:estimated_hours => 2, :done_ratio => 0)
      with_project_percent_done_settings('display_project_tab' => '1', 'enable_rest_api' => '1') do
        get :show, :params => { :project_id => test_project.identifier }
        assert_response :success
        assert_includes @response.body, '0%'
        assert_select 'p[data-ppd-unavailable]', :count => 0
        get :show, :params => { :project_id => test_project.identifier, :format => 'json' }
        payload = JSON.parse(@response.body).fetch('project_percent_done')
        assert_equal true, payload['progress_available']
        assert_equal 0, payload['percent_done']
        assert_equal 0.0, payload['raw_percent_done']
        assert_nil payload['unavailable_reason']
      end
    end
  end
end
