class User < ApplicationRecord
  belongs_to :pfm_user

  %i(
    first_name
    last_name
    email
    phone_number
  ).map do |a|
    delegate a, to: :pfm_user
  end
end
