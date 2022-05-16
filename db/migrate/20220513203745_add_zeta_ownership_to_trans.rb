class AddZetaOwnershipToTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :zeta_ownership, :boolean, null: false, default: false
  end
end
