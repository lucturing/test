class AddFeatureLimitedFlagToTeams < ActiveRecord::Migration[6.1]
  def change
    add_column :teams, :feature_limited, :boolean, default: false
  end
end
