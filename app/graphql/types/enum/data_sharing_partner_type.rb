module Types
  module Enum
    class DataSharingPartnerType < Base
      description 'External partners the user can give consent to share data with'

      ::DataSharingOptIn.partners.values.each { |val| value val }
    end
  end
end
