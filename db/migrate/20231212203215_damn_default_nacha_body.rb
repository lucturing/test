class DamnDefaultNachaBody < ActiveRecord::Migration[7.0]
  def change
    change_column :incoming_ach_data, :nacha_body, :jsonb, null: false, default: {}
  end
end
