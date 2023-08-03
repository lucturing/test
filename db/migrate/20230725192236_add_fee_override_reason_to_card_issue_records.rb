class AddFeeOverrideReasonToCardIssueRecords < ActiveRecord::Migration[7.0]
  def change
    add_column :card_issue_records, :fee_override_reason, :string
  end
end
