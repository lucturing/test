class AddCardProductIdToCardIssuanceRecords < ActiveRecord::Migration[6.1]
  def change
    add_column :card_issue_records, :card_product_id, :integer
  end
end
