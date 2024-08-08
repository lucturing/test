class AddIndexToIncomingAchData < ActiveRecord::Migration[7.0]
  def change
    add_index :incoming_ach_data,
              %i[name company_external_id account_id],
              name: 'index_incoming_ach_data_on_name_company_id_account_id'
  end
end
