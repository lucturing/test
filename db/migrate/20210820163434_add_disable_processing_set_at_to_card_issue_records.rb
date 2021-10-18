class AddDisableProcessingSetAtToCardIssueRecords < ActiveRecord::Migration[6.1]
  def change
    add_column :card_issue_records, :disable_processing_set_at, :datetime
  end
end
