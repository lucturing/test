# == Schema Information
#
# Table name: beta_emails
#
#  id           :bigint           not null, primary key
#  creator_type :string           not null
#  email        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :integer          not null
#
# Indexes
#
#  index_beta_emails_on_email  (email)
#
require 'rails_helper'

RSpec.describe BetaEmail, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
