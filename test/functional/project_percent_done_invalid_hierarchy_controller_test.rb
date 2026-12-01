require File.expand_path('../test_helper', __dir__)
require 'csv'

class ProjectPercentDoneInvalidHierarchyControllerTest < ActionController::TestCase
  tests ProjectPercentDoneController
  include ProjectPercentDoneTestSupport

  def setup
    @original_locale = I18n.locale
    @request.session[:user_id] = 1
  end

  teardown do
    I18n.locale = @original_locale
  end

  def test_details_and_filtered_csv_show_invalid_hierarchy_in_both_languages
    bad = create_test_issue(:subject => 'Invalid hierarchy task', :estimated_hours => 100)
    create_test_issue(:estimated_hours => 2)
    Issue.where(:id => bad.id).update_all(:lft => nil)
    with_project_percent_done_settings('display_project_tab' => '1') do
      %w[en bg].each do |locale|
        with_settings(:default_language => locale) do
          User.find(1).update!(:language => locale)
          get :show, :params => { :project_id => test_project.identifier }
          assert_response :success
          assert_select 'button[data-ppd-quick-filter="invalid_hierarchy"] span.ppd-filter-count-badge', :text => '1'
          assert_select 'button[data-ppd-quick-filter="parent_issue_excluded"] span.ppd-filter-count-badge', :text => '0'
          assert_select 'tr[data-ppd-secondary="invalid_hierarchy"]'
          assert_includes @response.body, I18n.t(:label_project_percent_done_reason_invalid_hierarchy, :locale => locale)
          get :show, :params => { :project_id => test_project.identifier, :format => 'csv',
            :table => 'not_included', :filter_quick => 'invalid_hierarchy' }
          assert_response :success
          rows = CSV.parse(@response.body.delete_prefix("\uFEFF"))
          assert_equal 2, rows.size
          assert_equal bad.id.to_s, rows.last.first
          assert_equal I18n.t(:label_project_percent_done_reason_invalid_hierarchy, :locale => locale), rows.last.last
        end
      end
    end
  end

  def test_private_invalid_rows_do_not_leak_in_details_or_filtered_csv
    public_bad = create_test_issue(:subject => 'Public broken task')
    private_bad = create_test_issue(:subject => 'Private broken task', :is_private => true)
    Issue.where(:id => [public_bad.id, private_bad.id]).update_all(:rgt => nil)
    user = User.where(:admin => false).where.not(:status => User::STATUS_ANONYMOUS).first
    @request.session[:user_id] = user.id
    with_project_percent_done_settings('display_project_tab' => '1') do
      get :show, :params => { :project_id => test_project.identifier }
      assert_response :success
      assert_includes @response.body, 'Public broken task'
      refute_includes @response.body, 'Private broken task'
      assert_select 'button[data-ppd-quick-filter="invalid_hierarchy"] span.ppd-filter-count-badge', :text => '1'
      get :show, :params => { :project_id => test_project.identifier, :format => 'csv',
        :table => 'not_included', :filter_quick => 'invalid_hierarchy' }
      assert_response :success
      assert_includes @response.body, 'Public broken task'
      refute_includes @response.body, 'Private broken task'
    end
  end
end
