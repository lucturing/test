class AddCompanionIdToCardIssueRecords < ActiveRecord::Migration[7.0]
  def change
    add_column :card_issue_records, :companion_id, :integer
  end
end
