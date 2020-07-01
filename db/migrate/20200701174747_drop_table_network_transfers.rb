class DropTableNetworkTransfers < ActiveRecord::Migration[6.0]
  def change
    drop_table :network_transfers
  end
end
