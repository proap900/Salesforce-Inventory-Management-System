import { LightningElement, api } from 'lwc';

export default class ProductLookupPicker extends LightningElement {
  @api label = 'Product';
  @api placeholder = 'Search Products...';
  @api searchPlaceholder = 'Search Products...';
  @api addButtonLabel = 'New Product';
  @api noResultsMessage = 'No products found.';
  @api lineKey;
  @api value;
  @api options = [];
  @api required = false;
  @api disabled = false;
  @api hideLabel = false;
  @api hideAddNew = false;

  isOpen = false;
  searchTerm = '';
  preventBlurClose = false;
  blurRequestToken = 0;

  get selectedOption() {
    return (this.options || []).find((option) => option.value === this.value);
  }

  get selectedLabel() {
    return this.selectedOption?.label || '';
  }

  get inputValue() {
    return this.isOpen ? this.searchTerm : this.selectedLabel;
  }

  get filteredOptions() {
    const normalizedSearchTerm = (this.searchTerm || '').trim().toLowerCase();
    if (!normalizedSearchTerm) {
      return this.decorateOptions(this.options || []);
    }

    return this.decorateOptions(
      (this.options || []).filter((option) =>
        (option?.label || '').toLowerCase().includes(normalizedSearchTerm)
      )
    );
  }

  get hasFilteredOptions() {
    return this.filteredOptions.length > 0;
  }

  get hasSearchTerm() {
    return (this.searchTerm || '').trim().length > 0;
  }

  get listHeading() {
    return this.hasSearchTerm ? 'Search Results' : 'Recent Items';
  }

  get requiredIndicator() {
    return this.required ? ' *' : '';
  }

  get comboboxClass() {
    return this.isOpen ? 'picker-combobox picker-combobox--open' : 'picker-combobox';
  }

  get inputClass() {
    return this.selectedLabel ? 'picker-input' : 'picker-input picker-input--placeholder';
  }

  decorateOptions(optionList) {
    return optionList.map((option) => ({
      ...option,
      isSelected: option.value === this.value,
      optionClass: option.value === this.value ? 'picker-option picker-option--selected' : 'picker-option'
    }));
  }

  handleInputFocus() {
    if (this.disabled) {
      return;
    }

    this.blurRequestToken += 1;

    this.isOpen = true;
    this.searchTerm = '';
    this.dispatchPickerFocus();
  }

  handleInputClick() {
    if (this.disabled) {
      return;
    }

    if (!this.isOpen) {
      this.isOpen = true;
      this.searchTerm = '';
      this.dispatchPickerFocus();
    }
  }

  handleSearchInput(event) {
    if (this.disabled) {
      return;
    }

    this.isOpen = true;
    this.searchTerm = event.target.value || '';
  }

  handleInputBlur() {
    if (this.preventBlurClose) {
      return;
    }

    const closeToken = ++this.blurRequestToken;
    Promise.resolve().then(() => {
      if (closeToken !== this.blurRequestToken) {
        return;
      }
      if (!this.preventBlurClose) {
        this.closeDropdown();
      }
    });
  }

  handleDropdownMouseDown() {
    this.blurRequestToken += 1;
    this.preventBlurClose = true;
  }

  handleDropdownMouseUp() {
    this.preventBlurClose = false;
  }

  handleOptionClick(event) {
    const selectedValue = event.currentTarget.dataset.value;
    this.dispatchEvent(
      new CustomEvent('valuechange', {
        detail: {
          lineKey: this.lineKey,
          value: selectedValue
        },
        bubbles: true,
        composed: true
      })
    );

    this.closeDropdown();
  }

  handleAddNewClick() {
    this.dispatchEvent(
      new CustomEvent('addnew', {
        detail: {
          lineKey: this.lineKey
        },
        bubbles: true,
        composed: true
      })
    );

    this.closeDropdown();
  }

  handleKeyDown(event) {
    if (event.key === 'Escape') {
      this.closeDropdown();
    }
  }

  closeDropdown() {
    this.isOpen = false;
    this.searchTerm = '';
    this.preventBlurClose = false;
  }

  dispatchPickerFocus() {
    this.dispatchEvent(
      new CustomEvent('pickerfocus', {
        detail: {
          lineKey: this.lineKey
        },
        bubbles: true,
        composed: true
      })
    );
  }
}
