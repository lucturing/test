class AddProfileSnapshotToApplications < ActiveRecord::Migration[6.0]
  def change
    add_column :account_applications, :profile_snapshot, :jsonb
  end
end
