#include "lauxlib.h"
#include "lua.h"
#include "luaconf.h"
#include "lualib.h"

/* local addition (wow-ui-mockup): Linux fork snapshots. */
#ifdef __linux__
#include <errno.h>
#include <string.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#endif

#ifndef ELUNE_VERSION
#error Must be compiled against Elune headers.
#endif

static int wowless_ext_getglobaltable(lua_State *L) {
  lua_settop(L, 0);
  lua_pushvalue(L, LUA_GLOBALSINDEX);
  return 1;
}

static int wowless_ext_setglobaltable(lua_State *L) {
  luaL_checktype(L, 1, LUA_TTABLE);
  lua_settop(L, 1);
  lua_pushvalue(L, LUA_GLOBALSINDEX);
  lua_insert(L, 1);
  lua_replace(L, LUA_GLOBALSINDEX);
  return 1;
}

#ifdef __linux__
static int wowless_ext_fork(lua_State *L) {
  pid_t pid = fork();
  if (pid < 0) {
    return luaL_error(L, "fork: %s", strerror(errno));
  }
  lua_pushinteger(L, pid);
  return 1;
}

static int wowless_ext_waitpid(lua_State *L) {
  pid_t pid = luaL_checkinteger(L, 1);
  luaL_argcheck(L, pid > 0, 1, "expected a child pid");
  int status;
  pid_t ret;
  do {
    ret = waitpid(pid, &status, 0);
  } while (ret < 0 && errno == EINTR);
  if (ret < 0) {
    return luaL_error(L, "waitpid: %s", strerror(errno));
  }
  lua_pushinteger(
      L, WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status));
  return 1;
}

static int wowless_ext_exit(lua_State *L) { _exit(luaL_checkinteger(L, 1)); }

static int wowless_ext_monotonic(lua_State *L) {
  struct timespec now;
  if (clock_gettime(CLOCK_MONOTONIC, &now) < 0) {
    return luaL_error(L, "clock_gettime: %s", strerror(errno));
  }
  lua_pushnumber(L, now.tv_sec * 1000.0 + now.tv_nsec / 1000000.0);
  return 1;
}
#endif

static struct luaL_Reg extlib[] = {
    {"getglobaltable", wowless_ext_getglobaltable},
    {"setglobaltable", wowless_ext_setglobaltable},
#ifdef __linux__
    {"fork",           wowless_ext_fork          },
    {"waitpid",        wowless_ext_waitpid       },
    {"_exit",          wowless_ext_exit          },
    {"monotonic",      wowless_ext_monotonic     },
#endif
    {NULL,             NULL                      }
};

int luaopen_wowless_ext(lua_State *L) {
  lua_newtable(L);
  luaL_register(L, NULL, extlib);
  return 1;
}
