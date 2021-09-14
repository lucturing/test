class BackfillContextOnCxEmails < ActiveRecord::Migration[6.1]
  def change
    CxEmail.update_all(context: 'lcb')
  end
end
