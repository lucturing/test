class AddPinPresentToTraces < ActiveRecord::Migration[7.0]
  def change
    add_column :traces, :pin_present, :boolean, default: false
  end
end
