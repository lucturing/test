class AddNamesToHouseholds < ActiveRecord::Migration[7.0]
  def change
    add_column :households, :name, :string
    Household.update_all(<<~SQL
      SELECT earliest_team.name
      FROM (
        SELECT
          households.id,
          teams.name,
          ROW_NUMBER() OVER (
            PARTITION BY households.id
            ORDER BY teams.created_at ASC
          ) AS row_number
        FROM households
        LEFT JOIN teams ON teams.household_id = households.id
        WHERE teams.archived_at IS NULL
      ) AS earliest_team
      WHERE earliest_team.id = households.id AND row_number = 1
    SQL
    )
  end
end