class ModifyPendingDisbursementsToBePolymorphic < ActiveRecord::Migration[6.1]
  def change
    add_column :pending_disbursements, :source_id, :integer
    add_column :pending_disbursements, :source_type, :string
    PendingDisbursement.update_all('source_id = transfer_id')
    PendingDisbursement.update_all(source_type: 'Transfer')

    add_index :pending_disbursements, %i[source_id source_type]
  end
end
