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
class BetaEmail < ApplicationRecord
  belongs_to :creator, polymorphic: true
end
