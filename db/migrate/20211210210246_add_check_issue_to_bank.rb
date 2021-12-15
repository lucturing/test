class AddCheckIssueToBank < ActiveRecord::Migration[6.1]
  def change
    add_column :banks, :check_issue, :boolean
  end
end
