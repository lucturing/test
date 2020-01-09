class AddSubtitleToAlerts < ActiveRecord::Migration[6.0]
  def change
    add_column :alerts, :subtitle, :string
  end
end
