class AddReplacementFieldsToCardsAndIssueRecords < ActiveRecord::Migration[7.0]
  def change
    add_column :card_issue_records, :replaces_card_id, :integer
    add_column :card_issue_records, :fee_code, :string
  end
end
