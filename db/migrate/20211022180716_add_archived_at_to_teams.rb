class AddArchivedAtToTeams < ActiveRecord::Migration[6.1]
  def change
    add_column :teams, :archived_at, :datetime
    add_column :teams, :archiver_id, :integer
    add_column :teams, :archiver_type, :string

    add_index :teams, :archived_at
  end
end
