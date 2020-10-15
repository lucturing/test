class MakeAdminsConcierges < ActiveRecord::Migration[6.0]
  def change
    Admin.where(
      email: %w[simon@askzeta.com jessica@askzeta.com aditi@askzeta.com]
    ).map { |admin| admin.add_role(:concierge) }
  end
end
