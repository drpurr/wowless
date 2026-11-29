#include "CascLib.h"

extern "C" {
#include "lauxlib.h"
#include "lua.h"
}

static const char *storage_str = "wowless.casclib.storage";

static int storage_gc(lua_State *L) {
  HANDLE *ph = (HANDLE *)luaL_checkudata(L, 1, storage_str);
  CascCloseStorage(*ph);
  return 0;
}

static int casc_open_storage(lua_State *L) {
  const char *path = luaL_checkstring(L, 1);
  HANDLE *h = (HANDLE *)lua_newuserdata(L, sizeof(HANDLE));
  luaL_getmetatable(L, storage_str);
  lua_setmetatable(L, -2);
  if (!CascOpenStorage(path, CASC_LOCALE_ENUS, h)) {
    luaL_error(L, "casc error %d", GetCascError());
  }
  return 1;
}

// local addition (wow-ui-mockup): read a file by FileDataID; returns its bytes, or nil and an error code.
static int storage_read(lua_State *L) {
  HANDLE *ph = (HANDLE *)luaL_checkudata(L, 1, storage_str);
  lua_Integer fdid = luaL_checkinteger(L, 2);
  HANDLE hf;
  if (!CascOpenFile(*ph, CASC_FILE_DATA_ID(fdid), CASC_LOCALE_ALL, CASC_OPEN_BY_FILEID, &hf)) {
    lua_pushnil(L);
    lua_pushinteger(L, GetCascError());
    return 2;
  }
  ULONGLONG size = 0;
  CascGetFileSize64(hf, &size);
  luaL_Buffer b;
  luaL_buffinit(L, &b);
  char chunk[65536];
  DWORD got = 0;
  ULONGLONG total = 0;
  while (total < size && CascReadFile(hf, chunk, sizeof(chunk), &got) && got > 0) {
    luaL_addlstring(&b, chunk, got);
    total += got;
  }
  CascCloseFile(hf);
  if (total != size) {
    lua_pushnil(L);
    lua_pushinteger(L, GetCascError());
    return 2;
  }
  luaL_pushresult(&b);
  return 1;
}

extern "C" int luaopen_tools_casclib(lua_State *L) {
  if (luaL_newmetatable(L, storage_str)) {
    lua_pushcfunction(L, storage_gc);
    lua_setfield(L, -2, "__gc");
    lua_newtable(L);
    lua_pushcfunction(L, storage_read);
    lua_setfield(L, -2, "read");
    lua_setfield(L, -2, "__index");
    lua_pushstring(L, storage_str);
    lua_setfield(L, -2, "__metatable");
  }
  lua_pop(L, 1);
  lua_pushcfunction(L, casc_open_storage);
  return 1;
}
