class AddContextToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :context, :string, null: false, default: 'transfer'
    add_index :transfers, :context
  end
end
