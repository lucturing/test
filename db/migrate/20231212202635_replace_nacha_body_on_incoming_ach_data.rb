class ReplaceNachaBodyOnIncomingAchData < ActiveRecord::Migration[7.0]
  def change
    remove_column :incoming_ach_data, :nacha_body
    add_column :incoming_ach_data, :nacha_body, :jsonb, null: false, default: '{}'
  end
end
