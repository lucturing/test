class ExtendAccountApplicationsForAdditional < ActiveRecord::Migration[7.0]
  def change
    add_column :account_applications, :application_type, :string, null: false, default: 'standard'
  end
end
