# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Reportable::IdentityMerger do
  let!(:user) { create(:user) }
  let!(:dupe) { Reportable::Identity.create() }
  # let!(:analytics) { AnalyticsEvent.create(event: 'viewed-something', reportable_identity_id: dupe) }

end
