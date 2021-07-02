class SyncCardProducts < ActiveRecord::Migration[6.1]
  def change
    Cards::SyncCardProducts.new(bank_client: 'fbo').process
  end
end
