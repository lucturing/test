class AddJuneAttestationToProfiles < ActiveRecord::Migration[6.1]
  def change
    add_column :profiles, :june_2022_attested_at, :datetime

    add_index :profiles, :june_2022_attested_at
  end
end
