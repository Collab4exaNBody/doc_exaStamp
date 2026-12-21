# Documentation

exaStamp documentation is built using [Zensical](https://zensical.org/).

## Prerequisities

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install zensical==0.0.71   # version used by the CI
# Behind a proxy that breaks SSL verification (e.g. at CEA):
pip install --trusted-host pypi.org --trusted-host pypi.python.org --trusted-host files.pythonhosted.org --proxy http://proxy.dam.intra.cea.fr:3128 zensical==0.0.71
```

## Preview as you write
  
Zensical includes a web server, so you can preview exaStamp documentation site as you write. The server will automatically rebuild the site when you make changes to source files. Start it with:

```bash
zensical serve
```
  
Point your browser to [localhost:8000](localhost:8000) and you should see it appear.

## Build exaStamp site

When you're finished editing, you can build a static site from your Markdown files with:

```bash
zensical build
```
  
The contents of this directory make up your project documentation. There's no need for operating a database or server, as it is completely self-contained.