class ChangeTransToSupportZetaTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :code, :string, default: 'other'
    add_index :trans, :code
  end
end
