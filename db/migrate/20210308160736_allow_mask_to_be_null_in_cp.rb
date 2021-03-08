class AllowMaskToBeNullInCp < ActiveRecord::Migration[6.0]
  def change
    change_column :counterparties, :mask, :string, null: true
  end
end
