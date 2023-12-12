class AddDirectionToIncomingAchDatum < ActiveRecord::Migration[7.0]
  def change
    add_column :incoming_ach_data, :direction, :string
  end
end
