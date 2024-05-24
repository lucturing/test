module Types
  class AdminCompanionType < Types::CompanionType
    field :account_applications,
          [Types::AdminAccountApplicationType],
          null: true
    field :person_applications, [Types::AdminPersonApplicationType], null: true
  end
end
