class Admin < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  {
    kevin: 'kevin@askzeta.com',
    onex: 'onex@askzeta.com',
    aditi: 'aditi@askzeta.com',
    jess: 'jessica@askzeta.com'
  }.map do |m, e|
    define_method "self.#{m}" do
      Admin.find_by(email: e)
    end

    define_method "#{m}?" do
      email == e
    end
  end
end
