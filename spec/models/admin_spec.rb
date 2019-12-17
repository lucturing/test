# == Schema Information
#
# Table name: admins
#
#  id                  :bigint           not null, primary key
#  current_sign_in_at  :datetime
#  current_sign_in_ip  :inet
#  email               :string           default(""), not null
#  encrypted_password  :string           default(""), not null
#  failed_attempts     :integer          default(0), not null
#  first_name          :string
#  last_name           :string
#  last_sign_in_at     :datetime
#  last_sign_in_ip     :inet
#  locked_at           :datetime
#  remember_created_at :datetime
#  sign_in_count       :integer          default(0), not null
#  time_zone           :string
#  unlock_token        :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  creator_id          :integer
#
# Indexes
#
#  index_admins_on_email         (email) UNIQUE
#  index_admins_on_unlock_token  (unlock_token) UNIQUE
#

require 'rails_helper'

RSpec.describe Admin, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
