class AddCtaAndContextToAlerts < ActiveRecord::Migration[6.1]
  def change
    add_column :alerts, :cta, :string
    add_column :alerts, :context, :string, default: 'informative'
    add_column :alerts, :deleted_at, :datetime, index: true
    add_column :alerts, :read_at, :datetime, index: true
  end
end
