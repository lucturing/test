# == Schema Information
#
# Table name: content_updates
#
#  id           :bigint           not null, primary key
#  app_version  :integer
#  body         :string           not null
#  cta_location :string
#  cta_text     :string
#  image_url    :string
#  segment      :string           default("unrestricted")
#  title        :string           not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  creator_id   :integer          not null
#
# Indexes
#
#  index_content_updates_on_app_version  (app_version)
#
class ContentUpdate < ApplicationRecord
  belongs_to :creator, class_name: 'Admin'
  enum segment: {
         unrestricted: 'unrestricted', # viewable by any user with sufficient version number
         vip: 'vip', # viewable by users with any currently VIP accounts
         not_subscribed: 'not_subscribed', # viewable by users not on a subscribed household
         subscribed: 'subscribed' # viewable by users who have a subscribed household
       }

  # Pass in any additional segments that the user has access to.
  # Always returns `unrestricted` updates.
  scope :including_segments,
        ->(*segments) { where(segment: [*segments, 'unrestricted']) }
end
