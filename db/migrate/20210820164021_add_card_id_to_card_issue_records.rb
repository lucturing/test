class AddCardIdToCardIssueRecords < ActiveRecord::Migration[6.1]
  def change
    add_column :card_issue_records, :card_id, :integer
    add_index :card_issue_records, :card_id
  end
end
