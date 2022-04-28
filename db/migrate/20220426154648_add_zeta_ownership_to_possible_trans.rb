class AddZetaOwnershipToPossibleTrans < ActiveRecord::Migration[6.1]
  def change
    add_column :possible_trans, :zeta_ownership, :boolean, default: false
  end
end
