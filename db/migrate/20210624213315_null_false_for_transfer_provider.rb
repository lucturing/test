class NullFalseForTransferProvider < ActiveRecord::Migration[6.1]
  def change
    change_column :transfers, :provider, :string, null: false
  end
end
