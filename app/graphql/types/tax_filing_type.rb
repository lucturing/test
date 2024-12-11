module Types
  class TaxFilingType < BaseObject
    field :id, ID, null: true

    # Controls
    field :editable,
          Boolean,
          null: true,
          description: 'Whether this tax filing can be continued by the user'
    def editable
      @object.parent_id.nil?
    end

    # Parent filing
    field :parent_id,
          ID,
          null: true,
          description: 'The ID of the parent tax filing'
    field :parent,
          Types::TaxFilingType,
          null: true,
          description: 'The parent tax filing'
    field :parent_filing_completed,
          Boolean,
          null: true,
          description: 'Whether or not the parent tax filing is completed'
    def parent_filing_completed
      @object&.parent&.filing_completed_at.present?
    end

    # Metadata
    field :user,
          Types::UserType,
          null: true,
          description: 'The owner of this tax filing'
    field :year, Integer, null: true, description: 'The year of tax filing'
    field :status,
          String,
          null: true,
          description: 'The rollup of the status for UI signaling',
          method: :usable_status
    field :billing_status,
          String,
          null: true,
          description: 'Zeta fee processing status'
    field :filing_type,
          String,
          null: true,
          description:
            'The type of tax filing, e.g. Individual vs Married filing jointly'
    field :state_filed_in,
          String,
          null: true,
          description:
            'The state (physical location in the US) the return is filed in'

    # Computed Amounts
    field :federal_tax_liability,
          Integer,
          null: true,
          description:
            'The amount owed to/refunded from Federal - positive is a refund, negative is owed'
    field :state_tax_liability,
          Integer,
          null: true,
          description:
            'The amount owed to/refunded from State - positive is a refund, negative is owed'

    # Timestamps
    field :filing_started_at, GraphQL::Types::ISO8601DateTime, null: true
    field :filing_submitted_at, GraphQL::Types::ISO8601DateTime, null: true
    field :filing_completed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :filing_cancelled_at, GraphQL::Types::ISO8601DateTime, null: true

    # CMS Content
    field :overview_ad_title,
          String,
          null: true,
          description: 'The title of the ad'
    field :overview_ad_cta_text,
          String,
          null: true,
          description: 'The secondary CTA language on the ad'
    field :overview_ad_bg_color,
          String,
          null: true,
          description: 'The background color of the ad'
    field :overview_ad_cta_location,
          String,
          null: true,
          description: 'The routing location of the ad'
    # Estimator Card Content
    field :estimator_card_title,
          String,
          null: true,
          description: 'The title to go on the estimator card'
    field :estimator_card_subtitle,
          String,
          null: true,
          description: 'The subtitle to go on the estimator card'
    field :estimator_card_amount_in_cents,
          Integer,
          null: true,
          description: 'The amount to go on the estimator card'
  end
end
