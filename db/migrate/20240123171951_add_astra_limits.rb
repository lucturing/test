class AddAstraLimits < ActiveRecord::Migration[7.0]
  def change
    add_column :banks, :min_day_astra_ach_credit_limit, :integer, null: false, default: 100000
    add_column :banks, :min_week_astra_ach_credit_limit, :integer, null: false, default: 100000
    add_column :banks, :min_month_astra_ach_credit_limit, :integer, null: false, default: 100000
    add_column :banks, :standard_day_astra_ach_credit_limit, :integer, null: false, default: 100000
    add_column :banks, :standard_week_astra_ach_credit_limit, :integer, null: false, default: 100000
    add_column :banks, :standard_month_astra_ach_credit_limit, :integer, null: false, default: 100000

    UserFeature.create(name: UserFeature::ASTRA, description: 'Access to use Astra')
  end
end
