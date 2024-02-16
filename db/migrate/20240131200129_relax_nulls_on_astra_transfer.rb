class RelaxNullsOnAstraTransfer < ActiveRecord::Migration[7.0]
  def change
    change_column :astra_transfers, :astra_destination_user_id, :string, null: true
    change_column :astra_transfers, :payment_type, :string, null: true
  end
end
