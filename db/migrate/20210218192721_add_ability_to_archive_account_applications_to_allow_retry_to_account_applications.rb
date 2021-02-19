class AddAbilityToArchiveAccountApplicationsToAllowRetryToAccountApplications < ActiveRecord::Migration[
  6.0
]
  def change
    add_column :account_applications, :archived_at, :datetime
    add_column :account_applications, :archiver_id, :integer
    add_index :account_applications, :archived_at
  end
end
