# == Schema Information
#
# Table name: admins
#
#  id                     :bigint           not null, primary key
#  current_sign_in_at     :datetime
#  current_sign_in_ip     :inet
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  failed_attempts        :integer          default(0), not null
#  first_name             :string
#  last_name              :string
#  last_sign_in_at        :datetime
#  last_sign_in_ip        :inet
#  locked_at              :datetime
#  remember_created_at    :datetime
#  reset_password_sent_at :string
#  reset_password_token   :string
#  roles                  :text             default([]), is an Array
#  sign_in_count          :integer          default(0), not null
#  time_zone              :string
#  unlock_token           :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  creator_id             :integer
#
# Indexes
#
#  index_admins_on_email                 (email) UNIQUE
#  index_admins_on_reset_password_token  (reset_password_token)
#  index_admins_on_unlock_token          (unlock_token) UNIQUE
#

class Admin < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable,
         :registerable,
         :recoverable,
         :rememberable,
         :validatable

  has_many :decryption_logs, as: :decrypter
  has_many :cx_complaints, as: :creator

  ROLES = %i[admin superadmin concierge].freeze

  {
    kevin: 'kevin@askzeta.com',
    aditi: 'aditi@askzeta.com',
    jess: 'jessica@askzeta.com'
  }.map do |m, e|
    define_singleton_method "#{m}" do
      Admin.find_by(email: e)
    end

    define_method "#{m}?" do
      email == e
    end
  end

  scope :concierge, -> { where('roles @> ?', '{concierge}') }

  def add_role(role)
    return false unless ROLES.include?(role.to_sym)
    return true if roles.include?(role.to_s)
    update(roles: roles + [role.to_s])
  end

  def remove_role(role)
    return false unless ROLES.include?(role.to_sym)
    update(roles: roles - [role.to_s])
  end

  def self.system_account
    Admin.find_by(email: 'engineering@askzeta.com') ||
      Admin.create(email: 'engineering@askzeta.com', password: SecureRandom.hex)
  end

  def self.sam
    Admin.find_by(email: 'engineering+sam@askzeta.com') ||
      Admin.create(
        email: 'engineering+sam@askzeta.com',
        password: SecureRandom.hex
      )
  end

  def full_name
    [first_name, last_name].join(' ')
  end
  alias_method :name, :full_name

  # JWT used for authentication
  def auth_token(expires_on: nil)
    AdminAuthToken.token(
      self,
      exp: expires_on.present? ? expires_on.to_i : 1.year.from_now.to_i
    )
  end
end
