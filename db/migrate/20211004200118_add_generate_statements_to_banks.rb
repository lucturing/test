class AddGenerateStatementsToBanks < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :generate_statements, :boolean
  end
end
