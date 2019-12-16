class PfmUser < PfmBase
  self.table_name = 'users'

  devise :database_authenticatable, authentication_keys: [:login]
  devise :registerable,
          :recoverable, :rememberable, :trackable, :validatable

  has_one :reportable_identity, -> (object) { unscope(where: :source_type).where(source_type: 'User') }, class_name: 'Reportable::Identity', as: :source
  has_many :reportable_events, through: :reportable_identity
  has_one :user

  class << self
    def kevin
      find_by(email: 'kevin@askzeta.com')
    end
  end

  def global_tracking_id
    reportable_identity&.global_id
  end

  # JWT used for authentication
  def auth_token(expires_on: nil)
    AuthToken.token(self, exp: expires_on.present? ? expires_on.to_i : 1.year.from_now.to_i)
  end

  # Used in 'magic links'. Same as `auth_token`, but expires in 3 days
  def temporary_auth_token
    AuthToken.token(self, exp: 3.days.from_now.to_i)
  end

  def self.find_by_phone_number(phone_number)
    User.where("profile @> hstore(:key, :value)", key: 'phone_number', value: phone_number).first
  end
end