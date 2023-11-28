class AddReceiptVerificationRunAtToComments < ActiveRecord::Migration[7.0]
  def change
    add_column :comments, :receipt_verification_run_at, :datetime
    add_column :comments, :sam_responded, :boolean, default: false, null: false
  end
end
