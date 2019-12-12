class PfmUser < PfmBase
  self.table_name = 'users'

  devise :database_authenticatable, authentication_keys: [:login]
  devise :registerable,
          :recoverable, :rememberable, :trackable, :validatable

  # Needed for email or phone login
  def login=(login)
    @login = login
  end

  # Needed for email or phone login
  def login
    @login || email || phone_number
  end

  # JWT used by React to authenticate GraphQL requests
  def auth_token
    return email if Rails.env.test?
    AuthToken.token(self)
  end

  # Used in 'magic links'. Same as `auth_token`, but expires in 3 days
  def temporary_auth_token
    return email if Rails.env.test?
    AuthToken.token(self, exp: 3.days.from_now.to_i)
  end

  def self.find_by_phone_number(phone_number)
    User.where("profile @> hstore(:key, :value)", key: 'phone_number', value: phone_number).first
  end

  # Needed for email or phone login
  def self.find_for_database_authentication(warden_conditions)
    conditions = warden_conditions.dup
    login = conditions.delete(:login)
    User.where(email: login.downcase).first || User.find_by_phone_number(login)
  end
end