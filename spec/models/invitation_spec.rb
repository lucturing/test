# == Schema Information
#
# Table name: invitations
#
#  id                :bigint           not null, primary key
#  body              :text             not null
#  claimed           :boolean          default(FALSE), not null
#  deliveries        :text             default([]), is an Array
#  email             :string
#  email_deliverable :boolean          default(TRUE), not null
#  onboarding_type   :string           default("main"), not null
#  subject           :text             not null
#  verification_code :string
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  recipient_id      :integer          not null
#  sender_id         :integer          not null
#
# Indexes
#
#  index_invitations_on_claimed  (claimed)
#

require 'rails_helper'

RSpec.describe Invitation, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
