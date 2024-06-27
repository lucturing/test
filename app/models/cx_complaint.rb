# == Schema Information
#
# Table name: cx_complaints
#
#  id                               :bigint           not null, primary key
#  complaint_origin                 :string           default("customer"), not null
#  creator_type                     :string           not null
#  cx_lead                          :string
#  date_of_complaint                :date             not null
#  date_of_resolution               :date
#  description                      :text             not null
#  escalate_to_piermont             :boolean          default(FALSE)
#  escalated_to_piermont_at         :datetime
#  raised_to_compliance             :boolean          default(FALSE), not null
#  received_by                      :string
#  reported_by                      :string
#  reported_to_regulatory_authority :boolean          default(FALSE)
#  resolution                       :text
#  status                           :string           not null
#  sub_tag                          :string
#  tag                              :string           not null
#  created_at                       :datetime         not null
#  updated_at                       :datetime         not null
#  conversation_id                  :integer
#  creator_id                       :integer          not null
#  requester_id                     :integer
#
# Indexes
#
#  index_cx_complaints_on_complaint_origin  (complaint_origin)
#
class CxComplaint < ApplicationRecord
  RESOLVED_STATUSES = %w[
    resolved
    resolved_confirmed_issues
    resolved_no_issues
  ].freeze
  PENDING_STATUSES = %w[pending under_investigation]

  enum complaint_origin: { customer: 'customer', internal: 'internal' }

  belongs_to :creator, polymorphic: true
  belongs_to :conversation, optional: true
  has_many :user_complaints
  has_many :users, through: :user_complaints
  has_many :cx_complaint_trans
  has_many :disputed_cx_complaint_trans,
           -> { submitted_for_chargeback },
           class_name: CxComplaintTran.name
  has_many :undisputed_cx_complaint_trans,
           -> { unsubmitted_for_chargeback },
           class_name: CxComplaintTran.name
  has_many :paid_out_by_zeta_cx_complaint_trans,
           -> { paid_out_by_zeta },
           class_name: CxComplaintTran.name

  # These transactions are ones that have been/are
  # being disputed with the bank
  has_many :trans, through: :disputed_cx_complaint_trans

  # These transactions are related to the user's
  # complaint, but are not being submitted for dispute
  has_many :undisputed_trans,
           through: :undisputed_cx_complaint_trans,
           source: :tran

  # These transactions were paid out by Zeta
  has_many :paid_out_by_zeta_trans,
           through: :paid_out_by_zeta_cx_complaint_trans,
           source: :tran

  accepts_nested_attributes_for :cx_complaint_trans, allow_destroy: true

  scope :resolved, -> { where(status: RESOLVED_STATUSES) }
  scope :unresolved, -> { where(status: PENDING_STATUSES) }

  after_create :update_fraud

  FILTERS = %w[all resolved unresolved]

  def set_related_transactions(
    disputed_ids: [],
    undisputed_ids: [],
    paid_out_by_zeta_ids: [],
    disputed_tx_info: [],
    undisputed_tx_info: [],
    paid_out_by_zeta_tx_info: []
  )
    update_attribute(
      'cx_complaint_trans_attributes',
      [
        *cx_complaint_trans.map { |cct| { id: cct.id, _destroy: true } },
        # DEPRECATED
        *disputed_ids.map do |id|
          { tran_id: id, relation_type: :submitted_for_chargeback }
        end,
        *undisputed_ids.map do |id|
          { tran_id: id, relation_type: :unsubmitted_for_chargeback }
        end,
        *paid_out_by_zeta_ids.map do |id|
          { tran_id: id, relation_type: :paid_out_by_zeta }
        end,
        # NEW
        *disputed_tx_info.map do |info|
          if info.is_a?(Hash)
            info = info.with_indifferent_access
            {
              tran_id: info[:tran_id],
              dispute_id: info[:dispute_id],
              relation_type: :submitted_for_chargeback
            }
          else
            {
              tran_id: info.try(:tran_id),
              dispute_id: info.try(:dispute_id),
              relation_type: :submitted_for_chargeback
            }
          end
        end,
        *undisputed_tx_info.map do |info|
          if info.is_a?(Hash)
            info = info.with_indifferent_access
            {
              tran_id: info[:tran_id],
              dispute_id: info[:dispute_id],
              relation_type: :unsubmitted_for_chargeback
            }
          else
            {
              tran_id: info.try(:tran_id),
              dispute_id: info.try(:dispute_id),
              relation_type: :unsubmitted_for_chargeback
            }
          end
        end,
        *paid_out_by_zeta_tx_info.map do |info|
          if info.is_a?(Hash)
            info = info.with_indifferent_access
            {
              tran_id: info[:tran_id],
              dispute_id: info[:dispute_id],
              relation_type: :paid_out_by_zeta
            }
          else
            {
              tran_id: info.try(:tran_id),
              dispute_id: info.try(:dispute_id),
              relation_type: :paid_out_by_zeta
            }
          end
        end
      ]
    )
  end

  def requester
    User.find_by(id: requester_id)
  end

  def user_ids
    user_complaints.distinct(:user_id).pluck(:user_id)
  end

  def update_fraud
    return unless tag.downcase.include?('dispute')
    Notifications::Event.instrument(
      Notifications::Event::FRAUD_DATA_UPDATE,
      user_id: requester_id
    )
  end
end
