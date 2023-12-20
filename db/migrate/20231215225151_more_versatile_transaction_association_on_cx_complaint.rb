class MoreVersatileTransactionAssociationOnCxComplaint < ActiveRecord::Migration[7.0]
  def change
    add_column :cx_complaint_trans, :relation_type, :string, null: false, default: 'disputed'
    add_index :cx_complaint_trans, [:cx_complaint_id, :tran_id, :relation_type], unique: true, name: :index_cx_complaint_trans_on_complaint_tran_and_relation_type
  end
end
