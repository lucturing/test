class RemoveFkFromFeatureAccessBecauseBadName < ActiveRecord::Migration[6.1]
  def change
    remove_foreign_key :feature_accesses, column: :owner_id
  end
end
