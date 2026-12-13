MAIN     := ctufit-thesis
# PlantUML clips images larger than 4096 px by default
export PLANTUML_LIMIT_SIZE := 16384
PUML_DIR := diagrams
IMG_DIR  := images/diagrams
PUMLS    := $(wildcard $(PUML_DIR)/*.puml)
IMGS     := $(patsubst $(PUML_DIR)/%.puml,$(IMG_DIR)/%.png,$(PUMLS))
# TeX Live's universal biber wrapper fails on this macOS ("extracting arm64
# binary with lipo failed"). If the system biber doesn't run, extract the
# native arm64 binary once into .cache/ and use that. Override with BIBER=...
BIBER_SYS   := $(shell command -v biber 2>/dev/null)
BIBER_LOCAL := .cache/biber
BIBER_OK    := $(shell biber --version >/dev/null 2>&1 && echo yes)
ifeq ($(BIBER_OK),yes)
BIBER ?= biber
BIBER_DEP :=
else
BIBER ?= $(abspath $(BIBER_LOCAL))
BIBER_DEP := $(BIBER_LOCAL)
endif
LATEXMK  := latexmk -xelatex -file-line-error -interaction=nonstopmode -halt-on-error \
            -e '$$biber=q{$(BIBER) %O %S}'

.PHONY: all pdf diagrams watch clean distclean

all: pdf

# Render every diagrams/<name>.puml to images/diagrams/<name>.png
# (keep the @startuml name equal to the file name)
diagrams: $(IMGS)

$(IMG_DIR)/%.png: $(PUML_DIR)/%.puml | $(IMG_DIR)
	plantuml -tpng -o $(abspath $(IMG_DIR)) $<

$(IMG_DIR):
	mkdir -p $@

$(BIBER_LOCAL):
	mkdir -p $(dir $@)
	lipo -thin arm64 $$(readlink -f $(BIBER_SYS)) -output $@
	chmod +x $@

# Compile the thesis with XeLaTeX (latexmk runs biber and reruns as needed)
pdf: diagrams $(BIBER_DEP)
	$(LATEXMK) $(MAIN).tex

# Recompile continuously on changes to tex/bib files
watch: diagrams $(BIBER_DEP)
	$(LATEXMK) -pvc $(MAIN).tex

# Remove LaTeX intermediates; keeps the PDF and rendered diagrams
clean:
	latexmk -c $(MAIN).tex
	rm -f $(MAIN).bbl $(MAIN).bcf $(MAIN).run.xml $(MAIN).xdv \
	      $(MAIN).xmpdata $(MAIN).lol texput.log texput.fls .aux .fdb_latexmk \
	      pdfa.xmpi
	find text -name '*.aux' -delete

# Also remove the PDF and rendered diagrams
distclean: clean
	rm -f $(MAIN).pdf $(IMGS)
