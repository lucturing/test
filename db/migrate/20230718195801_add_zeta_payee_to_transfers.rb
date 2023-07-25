class AddZetaPayeeToTransfers < ActiveRecord::Migration[7.0]
  def change
    add_column :transfers, :zeta_payee_id, :integer
  end
end
