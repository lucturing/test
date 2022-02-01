class BackfillStatementNames < ActiveRecord::Migration[6.1]
  def change
    Statement.all.find_each do |s|
      s.update(name: s.date.strftime("%b - %Y"))
    end
  end
end
