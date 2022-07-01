class AddFieldsToAnalyticsProfile < ActiveRecord::Migration[6.1]
  def change
    add_column :analytics_profiles, :branch_3p, :string
    add_column :analytics_profiles, :branch_channel, :string
    add_column :analytics_profiles, :branch_feature, :string
    add_column :analytics_profiles, :branch_campaign, :string
    add_column :analytics_profiles, :branch_ad_set_id, :string
    add_column :analytics_profiles, :branch_ad_set_name, :string
    add_column :analytics_profiles, :branch_campaign_id, :string
    add_column :analytics_profiles, :branch_publisher_name, :string
    add_column :analytics_profiles, :branch_ad_account_id, :string
    add_column :analytics_profiles, :branch_ad_partner_id, :string
    add_column :analytics_profiles, :branch_ad_partner_name, :string
    add_column :analytics_profiles, :branch_ad_format, :string
    add_column :analytics_profiles, :branch_campaign_type, :string
  end
end
