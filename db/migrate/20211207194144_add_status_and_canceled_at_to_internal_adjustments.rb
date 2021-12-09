class AddStatusAndCanceledAtToInternalAdjustments < ActiveRecord::Migration[6.1]
  def change
    add_column :internal_adjustments, :status, :string
    add_column :internal_adjustments, :canceled_at, :datetime

    add_index :internal_adjustments, :status
  end
end
