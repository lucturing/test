class RemoveCtaFromAlerts < ActiveRecord::Migration[6.1]
  def change
    remove_column :alerts, :cta, :string
  end
end
