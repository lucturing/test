# cdpt_11gja3y1cxgrhc - existing physical
# cdpt_11gja3w0cxgphx - existing virtual

# cdpt_11hmk5gs10qcn9m - new virtual Dark Green
# cdpt_11hmk5g410qcn2d - new virtual Pale Green
# cdpt_11hmk5gg10qcn83 - new virtual Trans Green
# cdpt_11hmk5f410qcm8n - new virtual Light Green
# cdpt_11hmk5h010qcnaz - new virtual individual account - yellow

# no more issuing on phx. all existing stay.
# any new virtual issued to joint is n9m product
# any new virtual issues to individual is naz

##### Sequence #####
# Sync card products with TP
# Set all the colors and configuration needed

# if the card id is the production id, turn off default on the
# existing virtual card product and move default to the new n9m

CardProduct.sync_upstream

existing_physical =
  CardProduct.find_by(external_id: 'cdpt_11gja3y1cxgrhc') ||
    CardProduct.find_by(external_id: 'cdpt_11ghafjw2xr2bh')
existing_virtual =
  CardProduct.find_by(external_id: 'cdpt_11gja3w0cxgphx') ||
    CardProduct.find_by(external_id: 'cdpt_11ghafjv2xr2bc')

# keep colors, is default, eligible for joint, eligible for individual
existing_physical.update(
  primary_color: 'EBF7F1',
  secondary_color: '3FB579',
  eligible_joint: true,
  eligible_individual: true,
  default: true,
  internal_name: 'Original Joint Physical Card',
  bank_client: 'fbo',
  modality: 'physical'
)

existing_virtual.update(
  primary_color: 'B0E6F2',
  secondary_color: '6EDAF2',
  eligible_joint: true,
  eligible_individual: true,
  default: true,
  internal_name: 'Original Joint Virtual Card',
  bank_client: 'fbo',
  modality: 'virtual',
  icon_top_color: '0D342D',
  icon_bottom_color: 'FFFFFF'
)

# new card products - none are default. rest of config is normal
CardProduct
  .find_by(external_id: 'cdpt_11hmk5gs10qcn9m')
  .update(
    primary_color: '195F53',
    secondary_color: '0D342D',
    eligible_joint: true,
    eligible_individual: false,
    default: false,
    internal_name: 'Joint Virtual Dark Green - Nov 2022',
    bank_client: 'fbo',
    modality: 'virtual'
  )

CardProduct
  .find_by(external_id: 'cdpt_11hmk5f410qcm8n')
  &.update(
    primary_color: '9ED9BB',
    secondary_color: '0D342D',
    eligible_joint: true,
    eligible_individual: false,
    default: false,
    internal_name: 'Joint Virtual Light Green - Nov 2022',
    bank_client: 'fbo',
    modality: 'virtual'
  )

CardProduct
  .find_by(external_id: 'cdpt_11hmk5g410qcn2d')
  &.update(
    primary_color: 'C8E8D7',
    secondary_color: '0D342D',
    eligible_joint: true,
    eligible_individual: false,
    default: false,
    internal_name: 'Joint Virtual Pale Green - Nov 2022',
    bank_client: 'fbo',
    modality: 'virtual'
  )

CardProduct
  .find_by(external_id: 'cdpt_11hmk5gg10qcn83')
  &.update(
    primary_color: 'EBF7F1',
    secondary_color: '0D342D',
    eligible_joint: true,
    eligible_individual: false,
    default: false,
    internal_name: 'Joint Virtual Trans Green - Nov 2022',
    bank_client: 'fbo',
    modality: 'virtual'
  )

# the new individual card - leave off until the mobile UI is updated.
CardProduct
  .find_by(external_id: 'cdpt_11hmk5h010qcnaz')
  &.update(
    primary_color: 'F1E08A',
    secondary_color: '665422',
    icon_top_color: '0D342D',
    icon_bottom_color: 'FFFFFF',
    eligible_joint: false,
    eligible_individual: true,
    default: false,
    internal_name: 'Individual Virtual Yellow - Nov 2022',
    bank_client: 'fbo',
    modality: 'virtual'
  )
