class AddIssueCardsFlagAccountApplication < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications, :automatically_issue_cards, :boolean, null: false, default: :false
  end
end
