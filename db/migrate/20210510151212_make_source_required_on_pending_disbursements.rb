class MakeSourceRequiredOnPendingDisbursements < ActiveRecord::Migration[6.1]
  def change
    change_column :pending_disbursements, :source_id, :integer, null: false
    change_column :pending_disbursements, :source_type, :string, null: false
  end
end
